const { pool } = require('../db');
const { overduePenaltyEnabled } = require('../config/env');
const { calculateLineAmount, feeQuantity } = require('../utils/billing');
const { processOverdueInvoices } = require('./overduePenalty');

const UTC_PLUS_7_MS = 7 * 60 * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;

function millisecondsUntilOverdueStatusUpdate(now = new Date()) {
    const localTime = new Date(now.getTime() + UTC_PLUS_7_MS);
    let nextLocalRun = Date.UTC(
        localTime.getUTCFullYear(),
        localTime.getUTCMonth(),
        localTime.getUTCDate(),
        0,
        5,
    );
    if (nextLocalRun <= localTime.getTime()) {
        nextLocalRun += DAY_MS;
    }
    return nextLocalRun - localTime.getTime();
}

function monthWindow(month) {
    const [year, monthNumber] = month.split('-').map(Number);
    const daysInMonth = new Date(Date.UTC(year, monthNumber, 0)).getUTCDate();
    return {
        start: `${month}-01`,
        end: `${month}-${String(daysInMonth).padStart(2, '0')}`,
        days: daysInMonth,
    };
}

function dueDateFor(month, issueDay, dueDay) {
    const [year, monthNumber] = month.split('-').map(Number);
    const dueMonth = dueDay > issueDay ? monthNumber : monthNumber + 1;
    const dueYear = dueMonth > 12 ? year + 1 : year;
    const normalizedMonth = dueMonth > 12 ? 1 : dueMonth;
    return `${dueYear}-${String(normalizedMonth).padStart(2, '0')}-${String(dueDay).padStart(2, '0')}`;
}

async function issueDueInvoices() {
    const client = await pool.connect();
    try {
        const currentDate = await client.query(
            `SELECT CURRENT_DATE::text AS today,
                    TO_CHAR(CURRENT_DATE, 'YYYY-MM') AS month,
                    EXTRACT(DAY FROM CURRENT_DATE)::int AS day`,
        );
        const { today, month, day } = currentDate.rows[0];
        const period = monthWindow(month);
        const dueContracts = await client.query(
            `SELECT id FROM hop_dong_thue
             WHERE trang_thai IN ('DA_KY', 'DA_CHAM_DUT')
               AND ngay_phat_hanh <= $1
               AND ngay_bat_dau <= $2::date
               AND COALESCE(ngay_ket_thuc, '9999-12-31'::date) >= $3::date
             ORDER BY id`,
            [day, period.end, period.start],
        );

        let issued = 0;
        for (const candidate of dueContracts.rows) {
            await client.query('BEGIN');
            try {
                const contractResult = await client.query(
                    `SELECT hd.id, hd.can_ho_id, hd.ngay_bat_dau, hd.ngay_ket_thuc,
                            hd.tien_thue, hd.ngay_phat_hanh, hd.ngay_den_han,
                            c.toa_nha_id, c.dien_tich
                     FROM hop_dong_thue hd
                     JOIN can_ho c ON c.id = hd.can_ho_id
                     WHERE hd.id = $1 AND hd.trang_thai IN ('DA_KY', 'DA_CHAM_DUT')
                     FOR UPDATE OF hd`,
                    [candidate.id],
                );
                if (contractResult.rows.length === 0) {
                    await client.query('COMMIT');
                    continue;
                }
                const contract = contractResult.rows[0];
                await client.query('SELECT id FROM can_ho WHERE id = $1 FOR UPDATE', [contract.can_ho_id]);
                if (contract.ngay_bat_dau > period.end
                    || (contract.ngay_ket_thuc && contract.ngay_ket_thuc < period.start)
                    || contract.ngay_phat_hanh > day) {
                    await client.query('COMMIT');
                    continue;
                }
                const fees = await client.query(
                    `SELECT id, ten, cach_tinh, don_gia, chu_ky
                     FROM khoan_phi WHERE toa_nha_id = $1 ORDER BY id`,
                    [contract.toa_nha_id],
                );
                const invoice = await client.query(
                    `INSERT INTO hoa_don_phi
                     (can_ho_id, hop_dong_id, thang, tong_tien, han_nop,
                      ngay_phat_hanh, trang_thai, nguon_phat_hanh)
                     VALUES ($1, $2, $3, 0, $4, $5, 'CHUA_THANH_TOAN', 'TU_DONG')
                     ON CONFLICT (can_ho_id, thang) DO NOTHING
                     RETURNING id`,
                    [
                        contract.can_ho_id,
                        contract.id,
                        month,
                        dueDateFor(month, contract.ngay_phat_hanh, contract.ngay_den_han),
                        `${month}-${String(contract.ngay_phat_hanh).padStart(2, '0')}`,
                    ],
                );
                if (invoice.rows.length === 0) {
                    await client.query('COMMIT');
                    continue;
                }
                const invoiceId = invoice.rows[0].id;
                await client.query(
                    `INSERT INTO chi_tiet_hoa_don
                     (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien)
                     VALUES ($1, NULL, $2, 1, $3, $3)`,
                    [invoiceId, `Tiền thuê căn hộ - ${month}`, contract.tien_thue],
                );
                for (const fee of fees.rows) {
                    const quantity = feeQuantity(fee, contract.dien_tich, month);
                    const lineAmount = calculateLineAmount(quantity, fee.don_gia);
                    await client.query(
                        `INSERT INTO chi_tiet_hoa_don
                         (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien)
                         VALUES ($1, $2, $3, $4, $5, $6)`,
                        [invoiceId, fee.id, fee.ten, quantity, fee.don_gia, lineAmount],
                    );
                }
                await client.query(
                    `UPDATE hoa_don_phi
                     SET tong_tien = (
                         SELECT COALESCE(SUM(thanh_tien), 0)
                         FROM chi_tiet_hoa_don WHERE hoa_don_id = $1
                     )
                     WHERE id = $1`,
                    [invoiceId],
                );
                await client.query('COMMIT');
                issued += 1;
            } catch (error) {
                await client.query('ROLLBACK');
                throw error;
            }
        }
        return { issued, asOf: today, period: month };
    } finally {
        client.release();
    }
}

async function sendInvoiceReminders() {
    const client = await pool.connect();
    try {
        const invoices = await client.query(
            `SELECT hd.id, hd.can_ho_id, hd.thang, hd.tong_tien, hd.han_nop
             FROM hoa_don_phi hd
             WHERE hd.trang_thai = 'CHUA_THANH_TOAN'
               AND hd.han_nop BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '3 days'
               AND NOT EXISTS (
                   SELECT 1 FROM hoa_don_nhac_nho nn
                   WHERE nn.hoa_don_id = hd.id
                     AND nn.loai = 'SAP_DEN_HAN'
               )
             ORDER BY hd.han_nop, hd.id`,
        );
        let sent = 0;
        for (const invoice of invoices.rows) {
            await client.query('BEGIN');
            try {
                const locked = await client.query(
                    `SELECT id FROM hoa_don_phi WHERE id = $1 FOR UPDATE`,
                    [invoice.id],
                );
                if (locked.rows.length === 0) {
                    await client.query('COMMIT');
                    continue;
                }
                const existing = await client.query(
                    `SELECT 1 FROM hoa_don_nhac_nho
                     WHERE hoa_don_id = $1 AND loai = 'SAP_DEN_HAN'`,
                    [invoice.id],
                );
                if (existing.rows.length > 0) {
                    await client.query('COMMIT');
                    continue;
                }
                const manager = await client.query(
                    `SELECT id FROM nguoi_dung WHERE vai_tro = 'QUAN_LY' ORDER BY id LIMIT 1`,
                );
                if (manager.rows.length === 0) {
                    throw new Error('Không thể phát thông báo hóa đơn: chưa có tài khoản quản lý');
                }
                const notification = await client.query(
                    `INSERT INTO thong_bao
                     (nguoi_dung_tao, tieu_de, noi_dung, pham_vi, can_ho_id)
                     VALUES ($1, $2, $3, 'CAN_HO', $4)
                     RETURNING id`,
                    [
                        manager.rows[0].id,
                        'Hóa đơn sắp đến hạn',
                        `Hóa đơn tháng ${invoice.thang}, số tiền ${invoice.tong_tien}, hạn nộp ${invoice.han_nop}.`,
                        invoice.can_ho_id,
                    ],
                );
                await client.query(
                    `INSERT INTO thong_bao_nguoi_nhan (thong_bao_id, nguoi_dung_id)
                     SELECT $1, cd.nguoi_dung_id
                     FROM cu_dan cd
                     WHERE cd.can_ho_id = $2
                       AND cd.bat_dau <= CURRENT_DATE
                       AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= CURRENT_DATE)
                     ON CONFLICT (thong_bao_id, nguoi_dung_id) DO NOTHING`,
                    [notification.rows[0].id, invoice.can_ho_id],
                );
                await client.query(
                    `INSERT INTO hoa_don_nhac_nho (hoa_don_id, loai, thong_bao_id)
                     VALUES ($1, 'SAP_DEN_HAN', $2)`,
                    [invoice.id, notification.rows[0].id],
                );
                await client.query('COMMIT');
                sent += 1;
            } catch (error) {
                await client.query('ROLLBACK');
                throw error;
            }
        }
        return sent;
    } finally {
        client.release();
    }
}

async function runInvoiceCycle() {
    const invoices = await issueDueInvoices();
    const reminders = await sendInvoiceReminders();
    const overdue = overduePenaltyEnabled
        ? await processOverdueInvoices()
        : { disabled: true };
    return { ...invoices, reminders, overdue };
}

function startInvoiceScheduler(intervalMs) {
    if (!Number.isInteger(intervalMs) || intervalMs < 60 * 1000) {
        throw new RangeError('Invoice scheduler interval must be an integer of at least 60000 ms');
    }
    let running = false;
    let stopped = false;
    let overdueStatusTimer;
    const run = async () => {
        if (running) {
            return;
        }
        running = true;
        try {
            const result = await runInvoiceCycle();
            console.log('Invoice scheduler completed:', result);
        } catch (error) {
            console.error('Invoice scheduler failed:', error.message);
        } finally {
            running = false;
        }
    };
    const timer = setInterval(run, intervalMs);
    timer.unref();
    const scheduleOverdueStatusUpdate = () => {
        overdueStatusTimer = setTimeout(async () => {
            try {
                const result = await pool.query(
                    `SELECT cap_nhat_hoa_don_qua_han(
                         (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date
                     ) AS updated`,
                );
                console.log('Overdue invoice statuses updated:', result.rows[0].updated);
            } catch (error) {
                console.error('Overdue invoice status update failed:', error.message);
            } finally {
                if (!stopped) {
                    scheduleOverdueStatusUpdate();
                }
            }
        }, millisecondsUntilOverdueStatusUpdate());
        overdueStatusTimer.unref();
    };
    scheduleOverdueStatusUpdate();
    void run();
    return () => {
        stopped = true;
        clearInterval(timer);
        clearTimeout(overdueStatusTimer);
    };
}

module.exports = {
    dueDateFor,
    millisecondsUntilOverdueStatusUpdate,
    monthWindow,
    issueDueInvoices,
    sendInvoiceReminders,
    processOverdueInvoices,
    runInvoiceCycle,
    startInvoiceScheduler,
};

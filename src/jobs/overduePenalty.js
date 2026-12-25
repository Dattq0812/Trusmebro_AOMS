const { pool } = require('../db');
const { addMoney, evaluateOverduePenalty, toCents } = require('../utils/overdue-penalty');

const ADVISORY_LOCK_KEY = 1732016132;
const PENALTY_LINE_NAME = 'Phí phụ thu chậm thanh toán';

function buildWarningContent(invoice, policy) {
    const total = addMoney(invoice.tien_goc, policy.penalty);
    if (policy.level === 0) {
        return [
            `Hóa đơn kỳ ${invoice.thang} của căn hộ ${invoice.ma_can_ho}, hạn nộp ${invoice.han_nop}, đã quá hạn ${policy.daysOverdue} ngày.`,
            `Số tiền gốc: ${invoice.tien_goc} VND. Hóa đơn đang trong thời gian ân hạn và chưa phát sinh phụ thu.`,
        ].join(' ');
    }

    return [
        `Hóa đơn kỳ ${invoice.thang} của căn hộ ${invoice.ma_can_ho}, hạn nộp ${invoice.han_nop}, đã quá hạn ${policy.daysOverdue} ngày.`,
        `Gốc: ${invoice.tien_goc} VND; phụ thu chậm thanh toán: ${policy.penalty} VND.`,
        `Tổng phải thanh toán hiện tại: ${total} VND.`,
    ].join(' ');
}

async function processOverdueInvoices({ dryRun = false, excludeApartments = [] } = {}) {
    const excluded = new Set(excludeApartments.map((code) => String(code).trim().toUpperCase()).filter(Boolean));
    const client = await pool.connect();
    let transactionOpen = false;

    try {
        await client.query('BEGIN');
        transactionOpen = true;
        const lock = await client.query('SELECT pg_try_advisory_xact_lock($1) AS locked', [ADVISORY_LOCK_KEY]);
        if (!lock.rows[0].locked) {
            await client.query('ROLLBACK');
            transactionOpen = false;
            return { dryRun, skipped: true, reason: 'job_already_running' };
        }

        const dateResult = await client.query(
            `SELECT (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date::text AS today`,
        );
        const asOf = dateResult.rows[0].today;
        const invoices = await client.query(
            `SELECT hd.id, hd.can_ho_id, hd.thang, hd.han_nop::text AS han_nop,
                   hd.ngay_phat_hanh, hd.tong_tien, hd.so_tien_phat,
                   hd.cap_canh_bao, hd.ma_canh_bao, c.ma_can_ho,
                   ($1::date - (hd.ngay_phat_hanh + 15))::int AS days_overdue
             FROM hoa_don_phi hd
             JOIN can_ho c ON c.id = hd.can_ho_id
             WHERE hd.trang_thai IN ('CHUA_THANH_TOAN', 'QUA_HAN')
               AND $1::date > hd.ngay_phat_hanh + 15
               AND NOT EXISTS (
                   SELECT 1 FROM thanh_toan tt
                   WHERE tt.hoa_don_id = hd.id
                     AND tt.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
               )
            ORDER BY hd.ngay_phat_hanh, hd.id
            FOR UPDATE OF hd SKIP LOCKED`,
            [asOf],
        );

        const stats = {
            dryRun,
            asOf,
            scanned: invoices.rowCount,
            excluded: 0,
            processed: 0,
            penaltyLinesCreated: 0,
            penaltyLinesUpdated: 0,
            alertsCreated: 0,
            recipientsCreated: 0,
            skippedNoPrincipal: 0,
            penaltyLinesRemoved: 0,
            invoicesUpdated: 0,
        };
        let managerId;

        for (const invoice of invoices.rows) {
            if (excluded.has(invoice.ma_can_ho.toUpperCase())) {
                stats.excluded += 1;
                continue;
            }

            const principalResult = await client.query(
                `SELECT COALESCE(SUM(thanh_tien) FILTER (WHERE loai_dong <> 'PHU_THU_QUA_HAN'), 0)::numeric(15, 2) AS tien_goc,
                        COUNT(*) FILTER (WHERE loai_dong = 'PHU_THU_QUA_HAN')::int AS so_dong_phat,
                        MAX(id) FILTER (WHERE loai_dong = 'PHU_THU_QUA_HAN') AS dong_phat_id,
                        MAX(ten_khoan) FILTER (WHERE loai_dong = 'PHU_THU_QUA_HAN') AS ten_dong_phat,
                        MAX(thanh_tien) FILTER (WHERE loai_dong = 'PHU_THU_QUA_HAN') AS tien_dong_phat
                 FROM chi_tiet_hoa_don
                 WHERE hoa_don_id = $1`,
                [invoice.id],
            );
            const principal = principalResult.rows[0].tien_goc;
            const policy = evaluateOverduePenalty(invoice.days_overdue, principal);
            if (!policy) {
                stats.skippedNoPrincipal += 1;
                continue;
            }
            if (principalResult.rows[0].so_dong_phat > 1) {
                throw new Error(`Hóa đơn #${invoice.id} có nhiều hơn một dòng phụ thu; cần đối soát trước khi tiếp tục.`);
            }

            const total = addMoney(principal, policy.penalty);
            if (toCents(policy.penalty) > 0n) {
                if (principalResult.rows[0].so_dong_phat === 0) {
                    await client.query(
                        `INSERT INTO chi_tiet_hoa_don
                         (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien, loai_dong)
                         VALUES ($1, NULL, $2, 1, $3, $3, 'PHU_THU_QUA_HAN')`,
                        [invoice.id, PENALTY_LINE_NAME, policy.penalty],
                    );
                    stats.penaltyLinesCreated += 1;
                } else if (toCents(principalResult.rows[0].tien_dong_phat) !== toCents(policy.penalty)
                    || principalResult.rows[0].ten_dong_phat !== PENALTY_LINE_NAME) {
                    await client.query(
                        `UPDATE chi_tiet_hoa_don
                         SET ten_khoan = $1, so_luong = 1, don_gia = $2, thanh_tien = $2
                         WHERE id = $3`,
                        [PENALTY_LINE_NAME, policy.penalty, principalResult.rows[0].dong_phat_id],
                    );
                    stats.penaltyLinesUpdated += 1;
                }
            } else if (principalResult.rows[0].so_dong_phat > 0) {
                await client.query(
                    `DELETE FROM chi_tiet_hoa_don
                     WHERE hoa_don_id = $1 AND loai_dong = 'PHU_THU_QUA_HAN'`,
                    [invoice.id],
                );
                stats.penaltyLinesRemoved += 1;
            }

            if (toCents(invoice.tong_tien) !== toCents(total)
                || toCents(invoice.so_tien_phat) !== toCents(policy.penalty)
                || invoice.cap_canh_bao !== policy.level
                || invoice.ma_canh_bao !== policy.code) {
                await client.query(
                    `UPDATE hoa_don_phi
                     SET tong_tien = $1,
                         cap_canh_bao = $2,
                         so_tien_phat = $3,
                         ma_canh_bao = $4
                     WHERE id = $5`,
                    [total, policy.level, policy.penalty, policy.code, invoice.id],
                );
                stats.invoicesUpdated += 1;
            }
            stats.processed += 1;

            const existingAlert = await client.query(
                `SELECT 1 FROM hoa_don_canh_bao_qua_han
                 WHERE hoa_don_id = $1 AND ma_canh_bao = $2`,
                [invoice.id, policy.code],
            );
            if (existingAlert.rowCount > 0) {
                continue;
            }

            if (!managerId) {
                const manager = await client.query(
                    `SELECT id FROM nguoi_dung
                     WHERE vai_tro = 'QUAN_LY'
                     ORDER BY id
                     LIMIT 1`,
                );
                if (manager.rowCount === 0) {
                    throw new Error('Không thể phát cảnh báo quá hạn: chưa có tài khoản quản lý.');
                }
                managerId = manager.rows[0].id;
            }

            const notification = await client.query(
                `INSERT INTO thong_bao (nguoi_dung_tao, tieu_de, noi_dung, pham_vi, can_ho_id)
                 VALUES ($1, $2, $3, 'CAN_HO', $4)
                 RETURNING id`,
                [
                    managerId,
                    `[${policy.code}] ${policy.label} kỳ ${invoice.thang} - Căn ${invoice.ma_can_ho} (HĐ #${invoice.id})`,
                    buildWarningContent({ ...invoice, tien_goc: principal }, policy),
                    invoice.can_ho_id,
                ],
            );
            const recipients = await client.query(
                `INSERT INTO thong_bao_nguoi_nhan (thong_bao_id, nguoi_dung_id)
                 SELECT $1, cd.nguoi_dung_id
                 FROM cu_dan cd
                 WHERE cd.can_ho_id = $2
                   AND cd.bat_dau <= $3::date
                   AND (cd.ket_thuc IS NULL OR cd.ket_thuc >= $3::date)
                 ON CONFLICT (thong_bao_id, nguoi_dung_id) DO NOTHING`,
                [notification.rows[0].id, invoice.can_ho_id, asOf],
            );
            if (recipients.rowCount === 0) {
                throw new Error(`Không thể phát cảnh báo hóa đơn #${invoice.id}: căn hộ không có cư dân đang hiệu lực.`);
            }
            await client.query(
                `INSERT INTO hoa_don_canh_bao_qua_han
                 (hoa_don_id, ma_canh_bao, cap_canh_bao, so_ngay_qua_han,
                  tien_goc, tien_phat, thong_bao_id)
                 VALUES ($1, $2, $3, $4, $5, $6, $7)`,
                [
                    invoice.id,
                    policy.code,
                    policy.level,
                    policy.daysOverdue,
                    principal,
                    policy.penalty,
                    notification.rows[0].id,
                ],
            );
            stats.alertsCreated += 1;
            stats.recipientsCreated += recipients.rowCount;
        }

        if (dryRun) {
            await client.query('ROLLBACK');
        } else {
            await client.query('COMMIT');
        }
        transactionOpen = false;
        return stats;
    } catch (error) {
        if (transactionOpen) {
            await client.query('ROLLBACK');
        }
        throw error;
    } finally {
        client.release();
    }
}

module.exports = { processOverdueInvoices };

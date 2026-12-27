function parseDecimal(value) {
    const text = String(value);
    const match = /^([+-]?)(\d+)(?:\.(\d+))?$/.exec(text);
    if (!match) {
        throw new TypeError('Giá trị tiền không hợp lệ');
    }
    const fractional = match[3] || '';
    const sign = match[1] === '-' ? -1n : 1n;
    return {
        integer: sign * BigInt(`${match[2]}${fractional}`),
        scale: fractional.length,
    };
}

function calculateLineAmount(quantity, unitPrice) {
    const quantityValue = parseDecimal(quantity);
    const priceValue = parseDecimal(unitPrice);
    const product = quantityValue.integer * priceValue.integer;
    const scale = quantityValue.scale + priceValue.scale;
    const cents = scale <= 2
        ? product * (10n ** BigInt(2 - scale))
        : (() => {
            const divisor = 10n ** BigInt(scale - 2);
            const quotient = product / divisor;
            const remainder = product % divisor;
            if (remainder === 0n) {
                return quotient;
            }
            const magnitude = remainder < 0n ? -remainder : remainder;
            return magnitude * 2n >= divisor
                ? quotient + (product < 0n ? -1n : 1n)
                : quotient;
        })();
    const absolute = cents < 0n ? -cents : cents;
    const formatted = `${absolute / 100n}.${String(absolute % 100n).padStart(2, '0')}`;
    return cents < 0n ? `-${formatted}` : formatted;
}

// Một tuần thuộc về tháng có ngày thứ Hai của tuần đó, nên không tuần nào bị thu hai lần.
function weeksInMonth(month) {
    const [year, monthNumber] = month.split('-').map(Number);
    const days = new Date(Date.UTC(year, monthNumber, 0)).getUTCDate();
    const firstWeekday = new Date(Date.UTC(year, monthNumber - 1, 1)).getUTCDay();
    const firstMonday = 1 + ((8 - firstWeekday) % 7);
    return Math.floor((days - firstMonday) / 7) + 1;
}

function feeQuantity(fee, area, month) {
    const perPeriod = fee.cach_tinh === 'THEO_M2' ? area
        : fee.cach_tinh === 'THEO_SO_LUONG' ? fee.so_luong || 0
            : 1;
    return fee.chu_ky === 'TUAN' ? calculateLineAmount(perPeriod, weeksInMonth(month)) : perPeriod;
}

// Các dòng phí của một căn trong tháng; khoản theo số lượng chưa nhập hoặc bằng 0 thì không có dòng.
async function loadFeeLines(client, apartment, month) {
    const fees = await client.query(
        `SELECT kp.id, kp.ten, kp.cach_tinh, kp.don_gia, kp.chu_ky, (
             SELECT sl.so_luong FROM so_luong_phi sl
             WHERE sl.khoan_phi_id = kp.id AND sl.can_ho_id = $2 AND sl.thang <= $3
             ORDER BY sl.thang DESC LIMIT 1
         ) AS so_luong
         FROM khoan_phi kp
         WHERE kp.toa_nha_id = $1
         ORDER BY kp.id`,
        [apartment.toaNhaId, apartment.id, month],
    );
    return fees.rows
        .map((fee) => {
            const quantity = feeQuantity(fee, apartment.dienTich, month);
            return { fee, quantity, amount: calculateLineAmount(quantity, fee.don_gia) };
        })
        .filter((line) => Number(line.quantity) > 0);
}

function canSubmitPayment(invoiceStatus) {
    return invoiceStatus === 'CHUA_THANH_TOAN' || invoiceStatus === 'QUA_HAN';
}

module.exports = { calculateLineAmount, weeksInMonth, feeQuantity, loadFeeLines, canSubmitPayment };

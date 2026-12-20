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

function canSubmitPayment(invoiceStatus) {
    return invoiceStatus === 'CHUA_THANH_TOAN' || invoiceStatus === 'QUA_HAN';
}

module.exports = { calculateLineAmount, canSubmitPayment };

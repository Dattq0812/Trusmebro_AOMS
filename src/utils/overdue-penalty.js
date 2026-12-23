const VND_CENTS_PER_THOUSAND = 100000n;

const tiers = [
    {
        level: 1,
        maxDays: 7,
        code: 'CANH_BAO_1',
        label: 'Cảnh báo quá hạn lần 1',
        fixedFeeCents: 5000000n,
        dailyRateNumerator: 1n,
        dailyRateDenominator: 2000n,
        capRateNumerator: 5n,
        capRateDenominator: 100n,
    },
    {
        level: 2,
        maxDays: 15,
        code: 'CANH_BAO_2',
        label: 'Cảnh báo quá hạn lần 2',
        fixedFeeCents: 10000000n,
        dailyRateNumerator: 1n,
        dailyRateDenominator: 1000n,
        capRateNumerator: 8n,
        capRateDenominator: 100n,
    },
    {
        level: 3,
        maxDays: Infinity,
        code: 'CANH_BAO_CUOI',
        label: 'Cảnh báo quá hạn cuối cùng',
        fixedFeeCents: 20000000n,
        dailyRateNumerator: 3n,
        dailyRateDenominator: 2000n,
        capRateNumerator: 10n,
        capRateDenominator: 100n,
    },
];

function toCents(value) {
    const text = String(value);
    const match = /^([+-]?)(\d+)(?:\.(\d{1,2}))?$/.exec(text);
    if (!match) {
        throw new TypeError('Giá trị tiền không hợp lệ');
    }
    const fractional = (match[3] || '').padEnd(2, '0');
    const cents = BigInt(`${match[2]}${fractional}`);
    return match[1] === '-' ? -cents : cents;
}

function fromCents(cents) {
    const sign = cents < 0n ? '-' : '';
    const absolute = cents < 0n ? -cents : cents;
    return `${sign}${absolute / 100n}.${String(absolute % 100n).padStart(2, '0')}`;
}

function divideRoundHalfUp(numerator, denominator) {
    return (numerator + denominator / 2n) / denominator;
}

function roundToNearestThousand(cents) {
    return divideRoundHalfUp(cents, VND_CENTS_PER_THOUSAND) * VND_CENTS_PER_THOUSAND;
}

function evaluateOverduePenalty(daysOverdue, principalValue) {
    const days = Number(daysOverdue);
    const principalCents = toCents(principalValue);
    if (!Number.isInteger(days) || days <= 0 || principalCents <= 0n) {
        return null;
    }

    if (days <= 3) {
        return {
            level: 0,
            code: 'NHAC_QUA_HAN',
            label: 'Nhắc nhở quá hạn',
            daysOverdue: days,
            billableDays: 0,
            principal: fromCents(principalCents),
            fixedFee: '0.00',
            dailyFee: '0.00',
            capAmount: '0.00',
            penalty: '0.00',
            capped: false,
        };
    }

    const tier = tiers.find((item) => days <= item.maxDays);
    const billableDays = BigInt(days - 3);
    const rawDailyFee = divideRoundHalfUp(
        principalCents * tier.dailyRateNumerator * billableDays,
        tier.dailyRateDenominator,
    );
    const rawPenalty = tier.fixedFeeCents + rawDailyFee;
    const roundedPenalty = roundToNearestThousand(rawPenalty);
    const capAmount = divideRoundHalfUp(
        principalCents * tier.capRateNumerator,
        tier.capRateDenominator,
    );
    const penalty = roundedPenalty > capAmount ? capAmount : roundedPenalty;

    return {
        level: tier.level,
        code: tier.code,
        label: tier.label,
        daysOverdue: days,
        billableDays: Number(billableDays),
        principal: fromCents(principalCents),
        fixedFee: fromCents(tier.fixedFeeCents),
        dailyFee: fromCents(roundToNearestThousand(rawDailyFee)),
        capAmount: fromCents(capAmount),
        penalty: fromCents(penalty),
        capped: roundedPenalty > capAmount,
    };
}

function addMoney(...values) {
    return fromCents(values.reduce((total, value) => total + toCents(value), 0n));
}

module.exports = {
    addMoney,
    evaluateOverduePenalty,
    fromCents,
    roundToNearestThousand,
    toCents,
};

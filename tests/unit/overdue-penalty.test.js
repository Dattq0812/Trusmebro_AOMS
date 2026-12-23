const test = require('node:test');
const assert = require('node:assert/strict');
const {
    evaluateOverduePenalty,
    roundToNearestThousand,
    toCents,
} = require('../../src/utils/overdue-penalty');

test('overdue policy applies grace period and each escalation boundary', () => {
    for (const days of [1, 2, 3]) {
        assert.equal(evaluateOverduePenalty(days, '10000000.00').level, 0);
    }

    assert.equal(evaluateOverduePenalty(4, '10000000.00').level, 1);
    assert.equal(evaluateOverduePenalty(7, '10000000.00').level, 1);
    assert.equal(evaluateOverduePenalty(8, '10000000.00').level, 2);
    assert.equal(evaluateOverduePenalty(15, '10000000.00').level, 2);
    assert.equal(evaluateOverduePenalty(16, '10000000.00').level, 3);
});

test('overdue policy rounds total fees and enforces the exact principal cap', () => {
    assert.equal(evaluateOverduePenalty(4, '10000000.00').penalty, '55000.00');
    assert.equal(evaluateOverduePenalty(8, '10000000.00').penalty, '150000.00');
    assert.equal(evaluateOverduePenalty(16, '10000000.00').penalty, '395000.00');
    assert.equal(evaluateOverduePenalty(1000, '10000000.00').penalty, '1000000.00');
    const exactCap = evaluateOverduePenalty(4, '1010001.00');
    assert.equal(exactCap.capAmount, '50500.05');
    assert.equal(exactCap.penalty, '50500.05');
    assert.equal(exactCap.capped, true);
    assert.equal(roundToNearestThousand(toCents('1500.00')), 200000n);
    assert.equal(evaluateOverduePenalty(0, '10000000.00'), null);
});

test('overdue policy rejects invalid money precision', () => {
    assert.throws(() => evaluateOverduePenalty(4, '100.001'), TypeError);
});

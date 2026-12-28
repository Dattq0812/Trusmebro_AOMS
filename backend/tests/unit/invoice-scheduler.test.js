const test = require('node:test');
const assert = require('node:assert/strict');
const { millisecondsUntilOverdueStatusUpdate } = require('../../src/jobs/invoiceScheduler');

test('daily overdue status update is scheduled for 00:05 UTC+7', () => {
    assert.equal(
        millisecondsUntilOverdueStatusUpdate(new Date('2026-01-01T17:04:59.000Z')),
        1000,
    );
    assert.equal(
        millisecondsUntilOverdueStatusUpdate(new Date('2026-01-01T17:05:00.000Z')),
        24 * 60 * 60 * 1000,
    );
});

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { buildSchema } = require('../../scripts/build-schema');

test('schema.sql matches the migrations', () => {
    const file = fs.readFileSync(path.join(__dirname, '..', '..', 'schema.sql'), 'utf8').replace(/\r\n/g, '\n');
    assert.ok(file === buildSchema(), 'Chạy npm run schema:build sau khi thêm migration');
});

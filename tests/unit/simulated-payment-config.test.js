const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const path = require('node:path');

const configPath = path.resolve(__dirname, '../../src/config/env.js');

function loadConfig(overrides) {
    const env = {
        ...process.env,
        DATABASE_URL: 'postgresql://test:test@db.example.test:5432/postgres',
        JWT_SECRET: 'test-secret-with-at-least-32-characters',
        PORT: '3000',
        SIMULATED_PAYMENT_ENABLED: 'true',
        SIMULATED_PAYMENT_TEST_DB_HOST: '',
        SIMULATED_PAYMENT_TEST_DB_NAME: '',
        SIMULATED_PAYMENT_TEST_DB_USER: '',
        SUPABASE_URL: '',
        SUPABASE_SERVICE_KEY: '',
        ...overrides,
    };
    return spawnSync(process.execPath, ['-e', `require(${JSON.stringify(configPath)})`], {
        env,
        encoding: 'utf8',
    });
}

test('simulation requires an isolated local test database or an explicit remote database match', () => {
    assert.equal(loadConfig({ DATABASE_URL: 'postgresql://test:test@localhost:5432/aoms_test' }).status, 0);
    assert.equal(loadConfig({ DATABASE_URL: 'postgresql://test:test@[::1]:5432/aoms_test' }).status, 0);
    assert.notEqual(loadConfig({ DATABASE_URL: 'postgresql://test:test@localhost:5432/aoms' }).status, 0);
    assert.notEqual(loadConfig({
        DATABASE_URL: 'postgresql://test:test@localhost:5432/aoms',
        SIMULATED_PAYMENT_TEST_DB_HOST: 'localhost:5432',
        SIMULATED_PAYMENT_TEST_DB_NAME: 'aoms',
        SIMULATED_PAYMENT_TEST_DB_USER: 'test',
    }).status, 0);
    assert.notEqual(loadConfig({}).status, 0);
    assert.notEqual(loadConfig({ SIMULATED_PAYMENT_TEST_DB_HOST: 'db.example.test:5432' }).status, 0);
    assert.notEqual(loadConfig({
        SIMULATED_PAYMENT_TEST_DB_HOST: 'other.example.test:5432',
        SIMULATED_PAYMENT_TEST_DB_NAME: 'postgres',
        SIMULATED_PAYMENT_TEST_DB_USER: 'test',
    }).status, 0);
    assert.notEqual(loadConfig({
        SIMULATED_PAYMENT_TEST_DB_HOST: 'db.example.test:5432',
        SIMULATED_PAYMENT_TEST_DB_NAME: 'other',
        SIMULATED_PAYMENT_TEST_DB_USER: 'test',
    }).status, 0);
    assert.notEqual(loadConfig({
        SIMULATED_PAYMENT_TEST_DB_HOST: 'db.example.test:5432',
        SIMULATED_PAYMENT_TEST_DB_NAME: 'postgres',
        SIMULATED_PAYMENT_TEST_DB_USER: 'other',
    }).status, 0);
    assert.equal(loadConfig({
        SIMULATED_PAYMENT_TEST_DB_HOST: 'db.example.test:5432',
        SIMULATED_PAYMENT_TEST_DB_NAME: 'postgres',
        SIMULATED_PAYMENT_TEST_DB_USER: 'test',
    }).status, 0);
    assert.equal(loadConfig({ SIMULATED_PAYMENT_ENABLED: 'false' }).status, 0);
});

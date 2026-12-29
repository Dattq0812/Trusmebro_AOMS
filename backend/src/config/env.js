const dotenv = require('dotenv');

dotenv.config();

const requiredVariables = ['DATABASE_URL', 'JWT_SECRET', 'PORT'];
const missingVariables = requiredVariables.filter((name) => !process.env[name]);

if (missingVariables.length > 0) {
    throw new Error(`Thiếu biến môi trường bắt buộc: ${missingVariables.join(', ')}`);
}

if (process.env.JWT_SECRET.length < 32) {
    throw new Error('JWT_SECRET phải có ít nhất 32 ký tự');
}

const port = Number(process.env.PORT);
if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('PORT phải là số nguyên trong khoảng 1-65535');
}

if (process.env.INVOICE_SCHEDULER_ENABLED !== undefined
    && !['true', 'false'].includes(process.env.INVOICE_SCHEDULER_ENABLED)) {
    throw new Error('INVOICE_SCHEDULER_ENABLED phải là true hoặc false');
}

if (process.env.OVERDUE_PENALTY_ENABLED !== undefined
    && !['true', 'false'].includes(process.env.OVERDUE_PENALTY_ENABLED)) {
    throw new Error('OVERDUE_PENALTY_ENABLED phải là true hoặc false');
}

if (process.env.SIMULATED_PAYMENT_ENABLED !== undefined
    && !['true', 'false'].includes(process.env.SIMULATED_PAYMENT_ENABLED)) {
    throw new Error('SIMULATED_PAYMENT_ENABLED phải là true hoặc false');
}
const simulatedPaymentEnabled = process.env.SIMULATED_PAYMENT_ENABLED === 'true';
if (simulatedPaymentEnabled) {
    const databaseUrl = new URL(process.env.DATABASE_URL);
    const databaseName = databaseUrl.pathname.slice(1);
    const localHost = ['localhost', '127.0.0.1', '[::1]'].includes(databaseUrl.hostname);
    const localTestDatabase = localHost && databaseName.endsWith('_test');
    const remoteTestDatabase = !localHost && Boolean(process.env.SIMULATED_PAYMENT_TEST_DB_HOST)
        && Boolean(process.env.SIMULATED_PAYMENT_TEST_DB_NAME)
        && Boolean(process.env.SIMULATED_PAYMENT_TEST_DB_USER)
        && databaseUrl.host === process.env.SIMULATED_PAYMENT_TEST_DB_HOST
        && databaseName === process.env.SIMULATED_PAYMENT_TEST_DB_NAME
        && decodeURIComponent(databaseUrl.username) === process.env.SIMULATED_PAYMENT_TEST_DB_USER;
    if (!localTestDatabase && !remoteTestDatabase) {
        throw new Error('Thanh toán giả lập chỉ được bật với database local *_test hoặc database thử nghiệm được cấu hình tường minh');
    }
}

const invoiceSchedulerIntervalMs = process.env.INVOICE_SCHEDULER_INTERVAL_MS === undefined
    ? 60 * 60 * 1000
    : Number(process.env.INVOICE_SCHEDULER_INTERVAL_MS);
if (!Number.isInteger(invoiceSchedulerIntervalMs) || invoiceSchedulerIntervalMs < 60 * 1000) {
    throw new Error('INVOICE_SCHEDULER_INTERVAL_MS phải là số nguyên ít nhất 60000');
}

const { SUPABASE_URL, SUPABASE_SERVICE_KEY, SUPABASE_BUCKET } = process.env;
if (Boolean(SUPABASE_URL) !== Boolean(SUPABASE_SERVICE_KEY)) {
    throw new Error('Cần đặt cả SUPABASE_URL và SUPABASE_SERVICE_KEY, hoặc bỏ trống cả hai');
}

module.exports = {
    port,
    imageStorage: SUPABASE_URL
        ? { url: SUPABASE_URL.replace(/\/+$/, ''), key: SUPABASE_SERVICE_KEY, bucket: SUPABASE_BUCKET || 'aoms-anh' }
        : null,
    allowedOrigins: (process.env.ALLOWED_ORIGINS || 'http://localhost:3000')
        .split(',')
        .map((origin) => origin.trim())
        .filter(Boolean),
    nodeEnv: process.env.NODE_ENV || 'development',
    invoiceSchedulerEnabled: process.env.INVOICE_SCHEDULER_ENABLED !== 'false',
    invoiceSchedulerIntervalMs,
    overduePenaltyEnabled: process.env.OVERDUE_PENALTY_ENABLED === 'true',
    simulatedPaymentEnabled,
};

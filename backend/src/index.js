const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const { port, allowedOrigins, invoiceSchedulerEnabled, invoiceSchedulerIntervalMs } = require('./config/env');
const { pool, truyVan } = require('./db');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');
const { xacThuc } = require('./middleware/auth');
const { mapNguoiDung } = require('./utils/response');

const app = express();

app.disable('x-powered-by');
app.use(helmet());
app.use(cors({
    origin(origin, callback) {
        if (!origin || allowedOrigins.includes(origin)) {
            return callback(null, true);
        }
        return callback(new Error('Origin không được phép'));
    },
}));
app.use(express.json({ limit: '1mb' }));

const loginLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 10,
    standardHeaders: true,
    legacyHeaders: false,
    message: { thanhCong: false, loi: 'Quá nhiều lần đăng nhập, vui lòng thử lại sau' },
});

const authRoutes = require('./routes/auth');
const apartmentRoutes = require('./routes/apartments');
const buildingRoutes = require('./routes/buildings');
const userRoutes = require('./routes/users');
const billingRoutes = require('./routes/billing');
const incidentRoutes = require('./routes/incidents');
const serviceRoutes = require('./routes/services');
const serviceBookingRoutes = require('./routes/service-bookings');
const contractRoutes = require('./routes/contracts');
const staffRoutes = require('./routes/staff');
const notificationReportRoutes = require('./routes/notifications-reports');
const demoRoutes = require('./routes/demo');
app.use('/api/auth/dang-nhap', loginLimiter);
app.use('/api/demo', demoRoutes);
app.use('/api/auth', authRoutes);
app.use('/api/can-ho', apartmentRoutes);
app.use('/api/toa-nha', buildingRoutes);
app.use('/api/nguoi-dung', userRoutes);
app.use('/api', billingRoutes);
app.use('/api/su-co', incidentRoutes);
app.use('/api', serviceRoutes);
app.use('/api', serviceBookingRoutes);
app.use('/api/hop-dong', contractRoutes);
app.use('/api/nhan-vien', staffRoutes);
app.use('/api', notificationReportRoutes);

app.get('/api/me', xacThuc, async (req, res, next) => {
    try {
        const result = await truyVan(
            `SELECT id, email, ho_ten, sdt, vai_tro
             FROM nguoi_dung
             WHERE id = $1`,
            [req.nguoiDung.id],
        );
        if (result.rows.length === 0) {
            return res.status(401).json({ thanhCong: false, loi: 'Tài khoản không còn tồn tại' });
        }
        res.json({ thanhCong: true, duLieu: mapNguoiDung(result.rows[0]) });
    } catch (error) {
        next(error);
    }
});

app.get('/health', async (req, res) => {
    try {
        await pool.query('SELECT 1');
        res.status(200).json({
            thanhCong: true,
            duLieu: { trangThai: 'OK', database: 'OK', thoiGian: new Date().toISOString() },
        });
    } catch (error) {
        console.error('Health check database failed:', error.code || error.name);
        res.status(503).json({
            thanhCong: false,
            loi: 'Database không khả dụng',
            duLieu: { trangThai: 'LOI', database: 'LOI', thoiGian: new Date().toISOString() },
        });
    }
});

app.use(notFoundHandler);
app.use(errorHandler);

let server;
let stopInvoiceScheduler;
function startServer() {
    server = app.listen(port, () => {
        console.log(`Server đang chạy tại port ${port}`);
    });
    if (invoiceSchedulerEnabled) {
        stopInvoiceScheduler = require('./jobs/invoiceScheduler')
            .startInvoiceScheduler(invoiceSchedulerIntervalMs);
    }
    return server;
}

async function shutdown(signal) {
    console.log(`Nhận ${signal}, đang dừng server...`);
    if (stopInvoiceScheduler) {
        stopInvoiceScheduler();
        stopInvoiceScheduler = null;
    }
    if (server) {
        await new Promise((resolve) => server.close(resolve));
    }
    await pool.end();
}

if (require.main === module) {
    startServer();
    process.once('SIGINT', () => shutdown('SIGINT').then(() => process.exit(0)));
    process.once('SIGTERM', () => shutdown('SIGTERM').then(() => process.exit(0)));
}

module.exports = { app, startServer, shutdown };

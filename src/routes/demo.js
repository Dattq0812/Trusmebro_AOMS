const express = require('express');

const router = express.Router();

const duLieuMau = {
    chiLaDuLieuMau: true,
    canHo: [
        {
            id: 9001,
            toaNhaId: 900,
            tenToaNha: 'Tòa nhà Demo',
            diaChiToaNha: 'Địa chỉ minh họa',
            maCanHo: 'DEMO-101',
            dienTich: 68.5,
            cuDan: [],
        },
    ],
    khoanPhi: [
        {
            id: 9001,
            toaNhaId: 900,
            tenToaNha: 'Tòa nhà Demo',
            ten: 'Phí quản lý mẫu',
            cachTinh: 'THEO_M2',
            donGia: '7000',
        },
    ],
    hoaDon: [
        {
            id: 9001,
            canHoId: 9001,
            maCanHo: 'DEMO-101',
            toaNhaId: 900,
            tenToaNha: 'Tòa nhà Demo',
            thang: '2026-11',
            tongTien: '479500',
            hanNop: '2026-11-30',
            trangThai: 'DA_THANH_TOAN',
        },
        {
            id: 9002,
            canHoId: 9001,
            maCanHo: 'DEMO-101',
            toaNhaId: 900,
            tenToaNha: 'Tòa nhà Demo',
            thang: '2026-10',
            tongTien: '479500',
            hanNop: '2026-10-30',
            trangThai: 'QUA_HAN',
        },
    ],
    chiTietHoaDon: [
        {
            id: 9001,
            hoaDonId: 9001,
            khoanPhiId: 9001,
            tenKhoan: 'Phí quản lý mẫu',
            soLuong: '68.5',
            donGia: '7000',
            thanhTien: '479500',
        },
        {
            id: 9002,
            hoaDonId: 9002,
            khoanPhiId: 9001,
            tenKhoan: 'Phí quản lý mẫu',
            soLuong: '68.5',
            donGia: '7000',
            thanhTien: '479500',
        },
    ],
    congNo: [
        {
            id: 9002,
            canHoId: 9001,
            maCanHo: 'DEMO-101',
            toaNhaId: 900,
            tenToaNha: 'Tòa nhà Demo',
            thang: '2026-10',
            tongTien: '479500',
            hanNop: '2026-10-30',
            trangThai: 'QUA_HAN',
        },
    ],
    thanhToan: [
        {
            id: 9001,
            hoaDonId: 9001,
            nguoiDungId: 9001,
            maGiaoDich: 'DEMO-TXN-9001',
            soTien: '479500',
            phuongThuc: 'CHUYEN_KHOAN',
            trangThai: 'DA_DUYET',
            ghiChu: 'Giao dịch minh họa',
            taoLuc: '2026-11-01T08:00:00.000Z',
            capNhatLuc: '2026-11-01T08:05:00.000Z',
            duyetBoi: 9000,
            duyetLuc: '2026-11-01T08:05:00.000Z',
        },
    ],
    bienLai: [
        {
            id: 9001,
            thanhToanId: 9001,
            hoaDonId: 9001,
            soBienLai: 'BL-DEMO-9001',
            soTien: '479500',
            phatHanhLuc: '2026-11-01T08:05:00.000Z',
        },
    ],
};

router.get('/', (req, res) => {
    res.json({ thanhCong: true, duLieu: duLieuMau });
});

module.exports = router;

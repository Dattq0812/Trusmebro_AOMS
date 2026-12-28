const express = require('express');
const { imageStorage } = require('../config/env');

const MAX_IMAGE_BYTES = 5 * 1024 * 1024;

const SIGNATURES = {
    'image/jpeg': (data) => data.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff])),
    'image/png': (data) => data.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])),
    'image/webp': (data) => data.toString('latin1', 0, 4) === 'RIFF' && data.toString('latin1', 8, 12) === 'WEBP',
};

const readImage = [
    express.raw({ type: Object.keys(SIGNATURES), limit: MAX_IMAGE_BYTES }),
    (req, res, next) => {
        if (!Buffer.isBuffer(req.body) || req.body.length === 0) {
            return res.status(415).json({ thanhCong: false, loi: 'Gửi ảnh JPEG, PNG hoặc WebP với đúng Content-Type' });
        }
        const type = req.headers['content-type'].split(';')[0].trim().toLowerCase();
        if (!SIGNATURES[type](req.body)) {
            return res.status(400).json({ thanhCong: false, loi: 'Tệp tải lên không phải ảnh hợp lệ' });
        }
        req.imageType = type;
        next();
    },
];

function storageError(statusCode, message) {
    return Object.assign(new Error(message), { statusCode, publicMessage: true });
}

async function storageRequest(method, path, options = {}) {
    if (!imageStorage) {
        throw storageError(503, 'Máy chủ chưa cấu hình nơi lưu ảnh');
    }
    const { url, key, bucket } = imageStorage;
    const headers = { ...options.headers, apikey: key };
    // Khóa mới (sb_secret_…) không phải JWT nên chỉ gửi ở apikey; khóa service_role cũ cần thêm Bearer.
    if (!key.startsWith('sb_')) headers.authorization = `Bearer ${key}`;
    let response;
    try {
        response = await fetch(`${url}/storage/v1/object/${bucket}/${path}`, {
            method, headers, body: options.body, signal: AbortSignal.timeout(30000),
        });
    } catch (error) {
        console.error('Supabase Storage request failed:', error.name);
        throw storageError(502, 'Không kết nối được nơi lưu ảnh');
    }
    if (!response.ok) {
        console.error('Supabase Storage responded', response.status, 'for', method);
        throw storageError(502, 'Nơi lưu ảnh từ chối yêu cầu');
    }
    return response;
}

/** Ghi đè ảnh cũ của cùng một bản ghi nên không để lại tệp thừa. */
async function uploadImage(path, req) {
    await storageRequest('POST', path, {
        headers: { 'content-type': req.imageType, 'x-upsert': 'true' },
        body: req.body,
    });
}

async function sendImage(path, res) {
    const image = await storageRequest('GET', path);
    res.set({
        'Content-Type': image.headers.get('content-type'),
        'Cache-Control': 'private, no-store',
    });
    res.send(Buffer.from(await image.arrayBuffer()));
}

module.exports = { readImage, uploadImage, sendImage };

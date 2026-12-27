// Ghép các migration thành schema.sql để dựng database trống bằng một tệp duy nhất.
const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..');
const directory = path.join(root, 'database', 'migrations');

function buildSchema() {
    const files = fs.readdirSync(directory).filter((file) => /^\d+_.+\.sql$/.test(file)).sort();
    const parts = files.map((file) => {
        const sql = fs.readFileSync(path.join(directory, file), 'utf8').replace(/\r\n/g, '\n').trim();
        return `-- ===== ${file} =====\n${sql}\n`;
    });
    return `-- Toàn bộ cấu trúc database AOMS. Chạy một lần trên database trống, sau đó chạy seed.sql.
-- Tệp này do \`npm run schema:build\` ghép từ database/migrations, không sửa tay.
BEGIN;

DO $$
BEGIN
    IF to_regclass('public.nguoi_dung') IS NOT NULL THEN
        RAISE EXCEPTION 'Database đã có bảng AOMS. schema.sql chỉ dành cho database trống; hãy dùng npm run migrate.';
    END IF;
END $$;

${parts.join('\n')}
-- Đánh dấu đã chạy để npm run migrate chỉ chạy các migration thêm sau này.
CREATE TABLE schema_migrations (
    version VARCHAR(255) PRIMARY KEY,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO schema_migrations (version) VALUES
${files.map((file) => `    ('${file}')`).join(',\n')};

COMMIT;
`;
}

if (require.main === module) {
    fs.writeFileSync(path.join(root, 'schema.sql'), buildSchema());
    console.log('Đã ghi schema.sql');
}

module.exports = { buildSchema };

require('dotenv').config();

function usage() {
    console.log([
        'Usage: node scripts/overdue-penalty.js [--dry-run | --apply] [--exclude=A-01,A-02]',
        'Requires AOMS_TEST_DATABASE_URL pointing to a local database whose name ends with _test.',
        'Dry-run is the default. --apply commits changes to that local test database only.',
    ].join('\n'));
}

function parseArgs(args) {
    let dryRun = true;
    let modeProvided = false;
    let excludeApartments = [];
    for (const arg of args) {
        if (arg === '--help') {
            return { help: true };
        }
        if (arg === '--dry-run' || arg === '--apply') {
            if (modeProvided) {
                throw new Error('Choose only one of --dry-run or --apply.');
            }
            modeProvided = true;
            dryRun = arg === '--dry-run';
            continue;
        }
        if (arg.startsWith('--exclude=')) {
            excludeApartments = arg.slice('--exclude='.length)
                .split(',')
                .map((code) => code.trim())
                .filter(Boolean);
            continue;
        }
        throw new Error(`Unknown option: ${arg}`);
    }
    return { dryRun, excludeApartments };
}

async function main() {
    const options = parseArgs(process.argv.slice(2));
    if (options.help) {
        usage();
        return;
    }

    const databaseUrl = process.env.AOMS_TEST_DATABASE_URL;
    if (!databaseUrl) {
        throw new Error('Set AOMS_TEST_DATABASE_URL to a local *_test database.');
    }
    const parsedUrl = new URL(databaseUrl);
    const databaseName = parsedUrl.pathname.slice(1);
    if (!['localhost', '127.0.0.1', '::1', '[::1]'].includes(parsedUrl.hostname)
        || !databaseName.endsWith('_test')) {
        throw new Error('Overdue penalty CLI only accepts a local database whose name ends with _test.');
    }

    process.env.DATABASE_URL = databaseUrl;
    process.env.DATABASE_SSL = 'false';
    const { pool } = require('../src/db');
    const { processOverdueInvoices } = require('../src/jobs/overduePenalty');
    try {
        const result = await processOverdueInvoices(options);
        console.log(JSON.stringify({ database: databaseName, ...result }, null, 2));
    } finally {
        await pool.end();
    }
}

main().catch((error) => {
    console.error(`Overdue penalty processing failed: ${error.message}`);
    process.exitCode = 1;
});

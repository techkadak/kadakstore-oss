import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadConfig, REPO_ROOT } from '../config.js';
import { createPool } from './pool.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

export async function runMigrations(pool) {
  const schemaPath = path.join(__dirname, 'schema.sql');
  const schemaSql = await fs.readFile(schemaPath, 'utf8');
  await pool.query(schemaSql);

  const categoriesPath = path.join(REPO_ROOT, 'catalog', 'categories.json');
  const categoriesRaw = await fs.readFile(categoriesPath, 'utf8');
  const categories = JSON.parse(categoriesRaw);

  for (const cat of categories) {
    await pool.query(
      `INSERT INTO categories (slug, name, icon_key, description, sort_order)
       VALUES ($1, $2, $3, $4, $5)
       ON CONFLICT (slug) DO UPDATE SET
         name = EXCLUDED.name,
         icon_key = EXCLUDED.icon_key,
         description = EXCLUDED.description,
         sort_order = EXCLUDED.sort_order`,
      [cat.slug, cat.name, cat.icon_key, cat.description, cat.sort_order],
    );
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const config = loadConfig();
  const pool = createPool(config);
  try {
    await runMigrations(pool);
    console.log('Migrations & category seeds completed.');
  } finally {
    await pool.end();
  }
}

import { createApp } from './app.js';
import { config } from './config.js';
import { JsonStore, emptyData } from './data/store.js';

async function main() {
  const store = new JsonStore({
    file: config.dbFile,
    seed: () => emptyData(),
  });
  await store.init();

  const app = createApp({ store, config });
  const server = app.listen(config.port, config.host, () => {
    const address = server.address();
    const port = typeof address === 'object' && address ? address.port : config.port;
    console.log(`Muallim Group API listening on http://${config.host}:${port}`);
    console.log(`Data file: ${config.dbFile}`);
  });

  const shutdown = (signal) => {
    console.log(`\nReceived ${signal}; shutting down.`);
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(1), 5000).unref();
  };

  process.on('SIGINT', () => shutdown('SIGINT'));
  process.on('SIGTERM', () => shutdown('SIGTERM'));
}

main().catch((error) => {
  console.error('Failed to start Muallim Group API:', error);
  process.exit(1);
});

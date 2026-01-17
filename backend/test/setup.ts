import 'reflect-metadata';

process.env.TZ = 'UTC';

beforeAll(async () => {
  console.log('Test environment initialized');
});

afterAll(async () => {
  console.log('Test environment cleanup');
});

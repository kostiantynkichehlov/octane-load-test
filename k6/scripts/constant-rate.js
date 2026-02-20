import http from 'k6/http';
import { check } from 'k6';
import { textSummary } from 'https://jslib.k6.io/k6-summary/0.1.0/index.js';

const TARGET_URL = __ENV.TARGET_URL || 'http://host.docker.internal:8000';
const SERVER_NAME = __ENV.SERVER_NAME || 'unknown';
const RATE = parseInt(__ENV.RATE || '10');

export const options = {
  scenarios: {
    constant_load: {
      executor: 'constant-arrival-rate',
      rate: RATE,
      timeUnit: '1s',
      duration: '1m',
      preAllocatedVUs: Math.ceil(RATE * 1.5),
      maxVUs: RATE * 5,
    },
  },
  thresholds: {
    http_req_duration: [`p(95)<${RATE <= 10 ? 3000 : 5000}`],
    http_req_failed: ['rate<0.05'],
  },
};

export default function () {
  const res = http.get(`${TARGET_URL}/sleep`);
  check(res, { 'status 200': (r) => r.status === 200 });
}

export function handleSummary(data) {
  return {
    stdout: textSummary(data, { indent: ' ', enableColors: true }),
    [`/results/${SERVER_NAME}-constant-rate.json`]: JSON.stringify(data, null, 2),
  };
}

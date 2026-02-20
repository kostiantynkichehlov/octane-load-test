import http from 'k6/http';
import { check } from 'k6';
import { textSummary } from 'https://jslib.k6.io/k6-summary/0.1.0/index.js';

const TARGET_URL = __ENV.TARGET_URL || 'http://host.docker.internal:8000';
const SERVER_NAME = __ENV.SERVER_NAME || 'unknown';
const MAX_RATE = parseInt(__ENV.MAX_RATE || '50');

export const options = {
  scenarios: {
    breakpoint: {
      executor: 'ramping-arrival-rate',
      startRate: 1,
      timeUnit: '1s',
      preAllocatedVUs: Math.ceil(MAX_RATE * 0.6),
      maxVUs: MAX_RATE * 2,
      stages: [
        { duration: '1m', target: Math.round(MAX_RATE * 0.25) },
        { duration: '1m', target: Math.round(MAX_RATE * 0.6) },
        { duration: '1m', target: MAX_RATE },
      ],
    },
  },
  thresholds: {
    http_req_failed: [{ threshold: 'rate<0.05', abortOnFail: true, delayAbortEval: '10s' }],
    http_req_duration: [{ threshold: 'p(99)<5000', abortOnFail: true, delayAbortEval: '10s' }],
  },
};

export default function () {
  const res = http.get(`${TARGET_URL}/sleep`);
  check(res, { 'status 200': (r) => r.status === 200 });
}

export function handleSummary(data) {
  return {
    stdout: textSummary(data, { indent: ' ', enableColors: true }),
    [`/results/${SERVER_NAME}-breakpoint.json`]: JSON.stringify(data, null, 2),
  };
}

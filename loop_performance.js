const { performance } = require("perf_hooks");
const start = performance.now();
let cnt = 0;
for (let index = 0; index < 1000000000; index++) {
    cnt++;
}
const end = performance.now();
console.log(`Time taken: ${end - start} ms`);
console.log(`Count: ${cnt}`);

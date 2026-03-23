const {
    Worker,
    isMainThread,
    parentPort,
    workerData,
} = require("worker_threads");
const os = require("os");

const totalIterations = 1_000_000_000;
const numThreads = os.cpus().length;
const chunkSize = Math.floor(totalIterations / numThreads);

const startTime = Date.now();
let completed = 0;
let total = 0;

// if (!isMainThread) {
//     let count = 0;
//     for (let i = workerData.start; i < workerData.end; i++) {
//         count++;
//     }
//     parentPort.postMessage(count);
// }

for (let i = 0; i < numThreads; i++) {
    const start = i * chunkSize;
    const end = i === numThreads - 1 ? totalIterations : (i + 1) * chunkSize;

    const worker = new Worker(__filename, {
        workerData: { start, end },
    });

    worker.on("message", (count) => {
        total += count;
        completed++;
        if (completed === numThreads) {
            console.log("Count:", total);
            console.log("API /ping took", Date.now() - startTime, "ms");
            console.log("Time:", new Date().toLocaleString());
        }
    });
}

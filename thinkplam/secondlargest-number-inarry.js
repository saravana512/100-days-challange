// const arr = [1, 2, 3, 45, 60, 70, 12, 44, 3];
const arr = [70, 60, 45, 3, 2, 1];

let secondLargestNumber = null;
let previousumber = null;

for (let i = 0; i < arr.length; i++) {
    const element = arr[i];

    if (secondLargestNumber === null && element) {
        secondLargestNumber = element;
    } else if (secondLargestNumber < element) {
        previousumber = secondLargestNumber;
        secondLargestNumber = element;
    }
}

console.log(previousumber ?? secondLargestNumber ?? "No second largest number");

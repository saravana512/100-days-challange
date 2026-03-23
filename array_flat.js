const a = [
    [7, 3],
    [
        1,
        2,
        [1, [1, 2, [1, 2, 3, [1, 2, 3, 4, [123456]]]]],
        [3, 5, [6, 7, 8], 9, [10, 11, 12]],
    ],
];

// Methos 1
const flatVal = a.flat(Infinity);
console.log("Method 1", flatVal);

// Method 2
const flatArr = [];
const recursiveFlat = (arr, length) => {
    for (let i = 0; i < length; i++) {
        const element = arr[i];
        if (typeof element === "number") {
            flatArr.push(element);
        } else {
            recursiveFlat(element, element.length);
        }
    }
};

recursiveFlat(a, a.length);
console.log(flatArr);

// Method 3
const recursiveFlatMethod3 = (arr) => {
    if (arr.length === 0) return [];

    const [first, ...rest] = arr;
    if (Array.isArray(first)) {
        return [...recursiveFlatMethod3(first), ...recursiveFlatMethod3(rest)];
    } else {
        return [first, ...recursiveFlatMethod3(rest)];
    }
};

console.log(recursiveFlatMethod3(a), "Method 3");

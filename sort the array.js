const sortArray = (arr) => {
    for (let index = 0; index < arr.length; index++) {
        const currentElement = arr[index];
        const nextElement = arr[index + 1];

        if (nextElement < currentElement) {
            arr[index] = nextElement;
            arr[index + 1] = currentElement;
        } else if (currentElement < nextElement) {
            arr[index] = nextElement;
            arr[index + 1] = currentElement;
        }
    }
    return arr;
};

console.log(sortArray([3, 1, 4, 2])); // [1, 2, 3, 4]
console.log(sortArray([10, 5, 8, 1])); // [1, 5, 8, 10]

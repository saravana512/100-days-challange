/**
 * @param {number[]} nums
 * @return {number[]}
 */
// var productExceptSelf = function (nums) {
//     const arr = [];
//     for (let i = 0; i < nums.length; i++) {
//         const element = nums[i];
//         let sum = null;
//         for (let j = 0; j < nums.length; j++) {
//             if (i === j) {
//                 continue;
//             } else {
//                 if (sum === null) sum = nums[j];
//                 else sum = sum * nums[j];
//             }
//         }
//         arr.push(sum);
//     }
//     return arr;
// };

// Optimised approach
/**
 * @param {number[]} nums
 * @return {number[]}
 */
var productExceptSelf = function (nums) {
    const result = new Array(nums.length).fill(1);

    let prefix = 1;

    // Step 1: Calculate prefix products
    for (let i = 0; i < nums.length; i++) {
        result[i] = prefix; // 1, 1, 2, 6
        prefix *= nums[i]; // 1, 2, 6, 24
    }

    console.log(result); // Debug: Check prefix products before calculating suffix products

    // Step 2: Calculate suffix products
    let suffix = 1;

    for (let i = nums.length - 1; i >= 0; i--) {
        console.log(
            `Before updating result[${i}]:`,
            result[i],
            "suffix:",
            suffix,
            "result:",
            result[i] * suffix,
        );
        result[i] *= suffix; // 6
        suffix *= nums[i]; // 1
    }

    return result;
};

// Test the function with the examples
console.log(productExceptSelf([1, 2, 3, 4])); // [24,12,8,6]
// console.log(productExceptSelf([-1, 1, 0, -3, 3])); // [0,0,9,0,0]

// Example 1:

// Input: nums = [1,2,3,4]
// Output: [24,12,8,6]
// Example 2:

// Input: nums = [-1,1,0,-3,3]
// Output: [0,0,9,0,0]

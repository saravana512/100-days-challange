// WAY 1
// Using new varibale to store non-duplicate letters

// const name = "aabbcc";
// let nonduplicate = "";
// const hashMap = new Map();

// for (let i = 0; i < name.length; i++) {
//     const element = name[i];

//     if (!hashMap.has(element)) {
//         hashMap.set(element, element);
//         nonduplicate += element;
//     }
// }

// console.log(name);
// console.log(nonduplicate);

// WAY 2
// const name = "aabbccddeeff".split("");
// const hashMap = new Map();

// for (let i = 0; i < name.length; i++) {
//     const element = name[i];

//     if (hashMap.has(element)) {
//         name.splice(i, 1);
//         i--;
//     } else {
//         hashMap.set(element, element);
//     }
// }

// console.log(name);

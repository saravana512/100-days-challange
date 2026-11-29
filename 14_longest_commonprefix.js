function longestCommonPrefix(strs) {
    let str = "";
    let tempvar = "";
    for (let i = 0; i < strs[0].length; i++) {
        tempvar = strs[0][i];

        for (let j = 0; j < strs.length; j++) {
            if (tempvar !== strs[j][i]) {
                return str;
            }
        }
        str += tempvar;
        tempvar = "";
    }

    return str;
}

const strs = ["flower", "flow", "flight"];
console.log(longestCommonPrefix(strs));

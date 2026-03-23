// https://www.youtube.com/shorts/hV_vHpIWt1s

class Name {
    name = "Demo";
    constructor(name) {
        this.name = name;
    }

    display(arg) {
        return `Hi this is ${this.name} -> ${arg}`;
    }
}

const method1 = new Name("demo11");
const method2 = new Name("demo2");
console.log(method2.display());
console.log(method1.display("one"));

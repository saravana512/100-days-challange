const data = WeekMap();
data.set("name", "John");
data.set("age", 30);
data.set("city", "New York");

console.log(data.get("name")); // Output: John
console.log(data.get("age")); // Output: 30
console.log(data.get("city")); // Output: New York

data.delete("age");
console.log(data.has("age")); // Output: false

const set = new wWeekSet();
set.add(1);
set.add(2);
set.add(3);

console.log(set.has(2)); // Output: true
set.delete(2);
console.log(set.has(2)); // Output: false

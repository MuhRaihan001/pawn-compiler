main() {
	new nums: int[]<owned> = [1, 2, 3];
	new ro: int[]<borrowed, const> = nums;

	// 1. Mutating through const/shared borrow -> error 318
	ro.push(4);
	ro.pop();
	ro.clear();

	// 2. Mutating owner while borrowed -> error 321
	nums.push(5);

	// 3. Passing owned slice to owned param without move -> error 317
	Take(nums);

	#pragma unused ro
}

stock Take(s: int[]<owned>) {
	#pragma unused s
}

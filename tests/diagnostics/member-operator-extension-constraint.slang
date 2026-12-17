//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK,non-exhaustive):

// A `static` member operator of a constrained generic extension is a candidate for `a + b` only
// when the operand type satisfies the extension's constraint: `float` conforms to `IAdd` but `int`
// does not, so `Box<int>` gets no `+`.

interface IAdd
{
    static This add(This left, This right);
}

extension float : IAdd
{
    static float add(float left, float right) { return left + right; }
}

struct Box<T>
{
    T value;
}

extension<T : IAdd> Box<T>
{
    static Box<T> operator+(Box<T> left, Box<T> right) { return { T.add(left.value, right.value) }; }
}

void test()
{
    Box<float> x = { 1.0f };
    Box<float> sum = x + x;

    Box<int> y = { 1 };
    Box<int> bad = y + y;
//CHECK:             ^ no overload for '+' applicable to arguments of type (Box<int>, Box<int>)
}

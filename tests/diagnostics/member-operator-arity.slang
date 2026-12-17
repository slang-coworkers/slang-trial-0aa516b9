//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// A non-static member operator overload must take all of its operands as parameters. Operator
// syntax passes every operand as an argument and never binds one to `this`, so a member such as
// `Box<T> operator+(Box<T> other)` in an extension can never be called by `left + right`. Such a
// declaration is rejected where it is written, with a note pointing to the free-function and
// static-member spellings. Static members, and members whose parameters take every operand, stay
// legal.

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
    Box<T> operator +(Box<T> other)
//CHECK:            ^ member 'operator+' can never be called with operator syntax
//CHECK:            ^ operator syntax passes 2 operand(s) as argument(s), never as 'this', but this non-static member takes 1 parameter(s)
//CHECK:            ^ declare 'operator+' as a free function or a 'static' member, with every operand as a parameter
    {
        return { T.add(value, other.value) };
    }

    // The call operator is looked up as a member of the callee's type.
    T operator()(T scale) { return T.add(value, scale); }
}

// The supported spelling of the same operator.
Box<T> operator +<T : IAdd>(Box<T> left, Box<T> right)
{
    return { T.add(left.value, right.value) };
}

struct Counter
{
    int count;

    Counter operator*(Counter other) { return { count * other.count }; }
//CHECK:            ^ member 'operator*' can never be called with operator syntax
//CHECK:            ^ takes 1 parameter(s)
//CHECK:            ^ declare 'operator*' as a free function

    Counter operator%<U>(U other) { return this; }
//CHECK:            ^ member 'operator%' can never be called with operator syntax
//CHECK:            ^ takes 1 parameter(s)
//CHECK:            ^ declare 'operator%' as a free function

    [mutating] void operator+=(Counter other) { count += other.count; }
//CHECK:                    ^^ member 'operator+=' can never be called with operator syntax
//CHECK:                    ^^ takes 1 parameter(s)
//CHECK:                    ^^ declare 'operator+=' as a free function

    bool operator==(Counter other) { return count == other.count; }
//CHECK:         ^^ member 'operator==' can never be called with operator syntax
//CHECK:         ^^ takes 1 parameter(s)
//CHECK:         ^^ declare 'operator==' as a free function

    // These take every operand as a parameter, so operator syntax inside the type selects them.
    static Counter operator/(Counter a, Counter b) { return { a.count / b.count }; }
    Counter operator-(Counter a, Counter b) { return { a.count - b.count }; }
    __prefix Counter operator!(Counter a) { return { a.count == 0 ? 1 : 0 }; }
    Counter operator?:(bool condition, Counter a, Counter b) { return a; }
    int operator()(int x) { return count + x; }

    Counter operator?:(Counter a, Counter b) { return a; }
//CHECK:            ^ member 'operator?:' can never be called with operator syntax
//CHECK:            ^ operator syntax passes 3 operand(s) as argument(s), never as 'this', but this non-static member takes 2 parameter(s)
//CHECK:            ^ declare 'operator?:' as a free function
}

extension Counter
{
    // Prefix operators whose only operand would have to be `this`.
    __prefix Counter operator~() { return { ~count }; }
//CHECK:                     ^ member 'operator~' can never be called with operator syntax
//CHECK:                     ^ operator syntax passes 1 operand(s) as argument(s), never as 'this', but this non-static member takes 0 parameter(s)
//CHECK:                     ^ declare 'operator~' as a free function

    Counter operator-() { return { -count }; }
//CHECK:            ^ member 'operator-' can never be called with operator syntax
//CHECK:            ^ passes 1 operand(s)
//CHECK:            ^ declare 'operator-' as a free function
}

interface IPlus
{
    // Reported once, although the parser also copies the default body into a separate generic.
    This operator+(This other) { return this; }
//CHECK:         ^ member 'operator+' can never be called with operator syntax
//CHECK:         ^ takes 1 parameter(s)
//CHECK:         ^ declare 'operator+' as a free function

    static This operator*(This a, This b);
}

namespace ops
{
    Counter operator+(Counter a, Counter b) { return { a.count + b.count }; }
}

[shader("compute")]
[numthreads(1, 1, 1)]
void main(uniform RWStructuredBuffer<float> output)
{
    Box<float> left = { 1.0f };
    Box<float> right = { 2.0f };
    Box<float> sum = left + right;
    output[0] = sum.value + left(3.0f);
}

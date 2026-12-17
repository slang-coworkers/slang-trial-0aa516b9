//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

// Operator syntax finds an operator overload declared as a free function in scope, or as a
// `static` member of an operand type, including a member of an applicable constrained generic
// extension; inside a type it also finds that type's members whose parameters take every operand,
// with the enclosing method's `this` as their receiver.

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

Box<T> operator+<T : IAdd>(Box<T> left, Box<T> right)
{
    return { T.add(left.value, right.value) };
}

extension<T : IAdd> Box<T>
{
    static Box<T> operator-(Box<T> left, Box<T> right)
    {
        return { T.add(left.value, T.add(right.value, right.value)) };
    }
}

struct Counter
{
    int count;

    static Counter operator*(Counter a, Counter b) { return { a.count * b.count }; }

    Counter operator-(Counter a, Counter b) { return { a.count - b.count + count }; }
    __prefix Counter operator~(Counter a) { return { count - a.count * 10 }; }

    Counter squared() { return this * this; }
    Counter minus(Counter other) { return this - other; }
    Counter negated() { return ~this; }
}

interface IDoubler
{
    static This operator+(This a, This b);
    This doubled() { return this + this; }
}

struct Doubler : IDoubler
{
    int value;
    static Doubler operator+(Doubler a, Doubler b) { return { a.value + b.value }; }
}

interface IWrapped
{
}

struct Wrapped<T> : IWrapped
{
    T value;

    static int operator%<U>(Wrapped<U> left, Wrapped<T> right) { return 42; }

    // Only the specialization found through the right operand, `Wrapped<float>`, applies.
    static int operator^(IWrapped left, Wrapped<T> right) { return 7; }
}

T quadrupled<T : IDoubler>(T x)
{
    T doubled = x + x;
    return doubled + doubled;
}

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Box<float> left = { 1.0f };
    Box<float> right = { 2.0f };
    outputBuffer[0] = int((left + right).value);
    outputBuffer[1] = int((left - right).value);

    Counter three = { 3 };
    Counter five = { 5 };
    Counter two = { 2 };
    outputBuffer[2] = (three * five).count;
    outputBuffer[3] = three.squared().count;
    outputBuffer[4] = five.minus(two).count;
    outputBuffer[5] = five.negated().count;

    Doubler six = { 6 };
    outputBuffer[6] = (six + six).value;
    outputBuffer[7] = six.doubled().value;
    outputBuffer[8] = quadrupled(six).value;

    Wrapped<int> wrappedInt = { 1 };
    Wrapped<float> wrappedFloat = { 2.0f };
    outputBuffer[9] = wrappedInt % wrappedInt;
    outputBuffer[10] = wrappedInt ^ wrappedFloat;

    // CHECK: type: int32_t
    // CHECK-NEXT: 3
    // CHECK-NEXT: 5
    // CHECK-NEXT: 15
    // CHECK-NEXT: 9
    // CHECK-NEXT: 8
    // CHECK-NEXT: -45
    // CHECK-NEXT: 12
    // CHECK-NEXT: 12
    // CHECK-NEXT: 24
    // CHECK-NEXT: 42
    // CHECK-NEXT: 7
}

using System.Text;

namespace Gyanodaya.Business;

/// <summary>
/// Minimal zero-dependency ISO/IEC 18004 QR Code encoder (Byte mode, Error Correction Level L, Versions 1..5).
/// </summary>
internal static class QrMatrixEncoder
{
    private static readonly int[] DataCodewordsL = [0, 19, 34, 55, 80, 108];
    private static readonly int[] EcCodewordsL = [0, 7, 10, 15, 20, 26];

    private static readonly byte[] ExpTable = BuildExpTable();
    private static readonly byte[] LogTable = BuildLogTable(ExpTable);

    public static bool[,] Encode(string text)
    {
        var payload = Encoding.UTF8.GetBytes(text);
        var version = 0;
        for (var v = 1; v <= 5; v++)
        {
            if (payload.Length + 2 <= DataCodewordsL[v])
            {
                version = v;
                break;
            }
        }
        if (version == 0)
            throw new ArgumentException("QR payload exceeds Version 5-L capacity (106 bytes).", nameof(text));

        var totalData = DataCodewordsL[version];
        var ecCount = EcCodewordsL[version];
        var dataCodewords = BuildDataCodewords(payload, totalData);
        var ecCodewords = ComputeReedSolomon(dataCodewords, ecCount);

        var allBits = new List<bool>((totalData + ecCount) * 8 + 7);
        foreach (var b in dataCodewords) AppendByte(allBits, b);
        foreach (var b in ecCodewords) AppendByte(allBits, b);
        while (allBits.Count < (totalData + ecCount) * 8 + 7) allBits.Add(false);

        var size = version * 4 + 17;
        var baseModules = new bool[size, size];
        var isFunction = new bool[size, size];

        DrawFunctionPatterns(version, size, baseModules, isFunction);

        var bestPenalty = int.MaxValue;
        bool[,]? bestMatrix = null;

        for (var mask = 0; mask < 8; mask++)
        {
            var candidate = (bool[,])baseModules.Clone();
            PlaceDataBits(candidate, isFunction, size, allBits, mask);
            DrawFormatBits(candidate, size, mask);
            var penalty = ComputePenalty(candidate, size);
            if (penalty < bestPenalty)
            {
                bestPenalty = penalty;
                bestMatrix = candidate;
            }
        }

        return bestMatrix!;
    }

    private static byte[] BuildDataCodewords(byte[] payload, int capacity)
    {
        var bits = new List<int>(capacity * 8);
        void PushBits(int val, int len)
        {
            for (var i = len - 1; i >= 0; i--) bits.Add((val >> i) & 1);
        }

        PushBits(0b0100, 4); // Byte mode
        PushBits(payload.Length, 8);
        foreach (var b in payload) PushBits(b, 8);

        var terminator = Math.Min(4, capacity * 8 - bits.Count);
        for (var i = 0; i < terminator; i++) bits.Add(0);
        while (bits.Count % 8 != 0) bits.Add(0);

        var codewords = new byte[capacity];
        var byteIndex = 0;
        for (var i = 0; i < bits.Count; i += 8)
        {
            var v = 0;
            for (var j = 0; j < 8; j++) v = (v << 1) | bits[i + j];
            codewords[byteIndex++] = (byte)v;
        }

        var toggle = true;
        while (byteIndex < capacity)
        {
            codewords[byteIndex++] = (byte)(toggle ? 0xEC : 0x11);
            toggle = !toggle;
        }
        return codewords;
    }

    private static byte[] ComputeReedSolomon(byte[] data, int ecCount)
    {
        var gen = BuildGeneratorPoly(ecCount);
        var result = new byte[ecCount];
        foreach (var b in data)
        {
            var factor = (byte)(b ^ result[0]);
            Array.Copy(result, 1, result, 0, ecCount - 1);
            result[ecCount - 1] = 0;
            if (factor != 0)
            {
                for (var j = 0; j < ecCount; j++)
                    result[j] ^= GfMul(gen[j], factor);
            }
        }
        return result;
    }

    private static byte[] BuildGeneratorPoly(int degree)
    {
        var poly = new byte[degree];
        poly[degree - 1] = 1;
        byte root = 1;
        for (var i = 0; i < degree; i++)
        {
            for (var j = 0; j < degree; j++)
            {
                poly[j] = GfMul(poly[j], root);
                if (j + 1 < degree) poly[j] ^= poly[j + 1];
            }
            root = GfMul(root, 2);
        }
        return poly;
    }

    private static byte GfMul(byte x, byte y) =>
        x == 0 || y == 0 ? (byte)0 : ExpTable[(LogTable[x] + LogTable[y]) % 255];

    private static byte[] BuildExpTable()
    {
        var t = new byte[256];
        var v = 1;
        for (var i = 0; i < 255; i++)
        {
            t[i] = (byte)v;
            v <<= 1;
            if ((v & 0x100) != 0) v ^= 0x11D;
        }
        return t;
    }

    private static byte[] BuildLogTable(byte[] exp)
    {
        var t = new byte[256];
        for (var i = 0; i < 255; i++) t[exp[i]] = (byte)i;
        return t;
    }

    private static void DrawFunctionPatterns(int version, int size, bool[,] m, bool[,] fn)
    {
        void SetFn(int r, int c, bool dark)
        {
            if (r < 0 || c < 0 || r >= size || c >= size) return;
            m[r, c] = dark;
            fn[r, c] = true;
        }

        void DrawFinder(int row, int col)
        {
            for (var dr = -1; dr <= 7; dr++)
            {
                for (var dc = -1; dc <= 7; dc++)
                {
                    var dist = Math.Max(Math.Abs(dr - 3), Math.Abs(dc - 3));
                    var dark = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6 && dist != 2;
                    SetFn(row + dr, col + dc, dark);
                }
            }
        }

        DrawFinder(0, 0);
        DrawFinder(0, size - 7);
        DrawFinder(size - 7, 0);

        // Timing patterns
        for (var i = 8; i < size - 8; i++)
        {
            SetFn(6, i, i % 2 == 0);
            SetFn(i, 6, i % 2 == 0);
        }

        // Single non-overlapping alignment pattern for Versions 2..5
        if (version >= 2)
        {
            var center = size - 7;
            for (var dr = -2; dr <= 2; dr++)
            {
                for (var dc = -2; dc <= 2; dc++)
                {
                    SetFn(center + dr, center + dc, Math.Max(Math.Abs(dr), Math.Abs(dc)) != 1);
                }
            }
        }

        // Dark module
        SetFn(size - 8, 8, true);

        // Reserve format info cells
        for (var i = 0; i < 9; i++)
        {
            if (i != 6) { fn[8, i] = true; fn[i, 8] = true; }
        }
        for (var i = 0; i < 8; i++)
        {
            fn[8, size - 1 - i] = true;
            if (i < 7) fn[size - 1 - i, 8] = true;
        }
    }

    private static void PlaceDataBits(bool[,] m, bool[,] fn, int size, List<bool> bits, int mask)
    {
        var idx = 0;
        for (var right = size - 1; right >= 1; right -= 2)
        {
            if (right == 6) right = 5;
            for (var vert = 0; vert < size; vert++)
            {
                var upward = ((right + 1) & 2) == 0;
                var r = upward ? size - 1 - vert : vert;
                for (var j = 0; j < 2; j++)
                {
                    var c = right - j;
                    if (!fn[r, c])
                    {
                        var bit = idx < bits.Count && bits[idx++];
                        m[r, c] = bit ^ MaskBit(mask, r, c);
                    }
                }
            }
        }
    }

    private static bool MaskBit(int mask, int r, int c) => mask switch
    {
        0 => (r + c) % 2 == 0,
        1 => r % 2 == 0,
        2 => c % 3 == 0,
        3 => (r + c) % 3 == 0,
        4 => (r / 2 + c / 3) % 2 == 0,
        5 => r * c % 2 + r * c % 3 == 0,
        6 => (r * c % 2 + r * c % 3) % 2 == 0,
        7 => ((r + c) % 2 + r * c % 3) % 2 == 0,
        _ => false
    };

    private static void DrawFormatBits(bool[,] m, int size, int mask)
    {
        // ECC Level L = 01
        var data = (0b01 << 3) | mask;
        var rem = data;
        for (var i = 0; i < 10; i++) rem = (rem << 1) ^ ((rem >> 9) * 0x537);
        var bits = ((data << 10) | rem) ^ 0x5412;

        // Copy 1: top-left around finder (MSB bit 14 at (8,0) .. LSB bit 0 at (0,8))
        for (var i = 0; i <= 5; i++) m[8, i] = GetBit(bits, 14 - i);
        m[8, 7] = GetBit(bits, 8);
        m[8, 8] = GetBit(bits, 7);
        m[7, 8] = GetBit(bits, 6);
        for (var i = 0; i <= 5; i++) m[i, 8] = GetBit(bits, i);

        // Copy 2: bottom-left & top-right (MSB bit 14 at (size-1,8) .. bit 8 at (size-7,8); bit 7..0 at (8,size-8..size-1))
        for (var i = 0; i <= 7; i++) m[8, size - 1 - i] = GetBit(bits, i);
        for (var i = 0; i <= 6; i++) m[size - 1 - i, 8] = GetBit(bits, 14 - i);
    }

    private static bool GetBit(int val, int i) => ((val >> i) & 1) != 0;

    private static void AppendByte(List<bool> bits, byte b)
    {
        for (var i = 7; i >= 0; i--) bits.Add(((b >> i) & 1) != 0);
    }

    private static int ComputePenalty(bool[,] m, int size)
    {
        var penalty = 0;
        for (var r = 0; r < size; r++)
        {
            var runLen = 1;
            for (var c = 1; c < size; c++)
            {
                if (m[r, c] == m[r, c - 1]) { runLen++; }
                else { if (runLen >= 5) penalty += 3 + (runLen - 5); runLen = 1; }
            }
            if (runLen >= 5) penalty += 3 + (runLen - 5);
        }
        for (var c = 0; c < size; c++)
        {
            var runLen = 1;
            for (var r = 1; r < size; r++)
            {
                if (m[r, c] == m[r - 1, c]) { runLen++; }
                else { if (runLen >= 5) penalty += 3 + (runLen - 5); runLen = 1; }
            }
            if (runLen >= 5) penalty += 3 + (runLen - 5);
        }
        for (var r = 0; r < size - 1; r++)
        {
            for (var c = 0; c < size - 1; c++)
            {
                var v = m[r, c];
                if (m[r, c + 1] == v && m[r + 1, c] == v && m[r + 1, c + 1] == v) penalty += 3;
            }
        }
        return penalty;
    }
}

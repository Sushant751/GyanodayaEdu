using Gyanodaya.Data;
using System.Globalization;
using System.Text;

namespace Gyanodaya.Business;

internal static class CertificatePdfGenerator
{
    public static byte[] BuildA4LandscapeCertificate(
        CertificateGenerationDataRow data,
        string certificateNumber,
        string verificationKey,
        string verifyUrl,
        string? gradeOrNote)
    {
        // A4 Landscape: 842 x 595 pt
        var sb = new StringBuilder();

        // Warm parchment background fill + triple classic border
        sb.AppendLine("0.996 0.988 0.945 rg 0 0 842 595 re f");
        sb.AppendLine("0.082 0.118 0.294 RG 3 w 24 24 794 547 re S");
        sb.AppendLine("0.851 0.624 0.145 RG 2 w 34 34 774 527 re S");
        sb.AppendLine("0.082 0.118 0.294 RG 1 w 42 42 758 511 re S");

        // Top navy & gold ribbon bar
        sb.AppendLine("0.082 0.118 0.294 rg 42 478 758 75 re f");
        sb.AppendLine("0.851 0.624 0.145 rg 42 472 758 6 re f");

        // Corner accents
        sb.AppendLine("0.851 0.624 0.145 rg 42 528 24 25 re f 776 528 24 25 re f 42 42 24 24 re f 776 42 24 24 re f");

        // Header text
        DrawCenteredText(sb, "GYANODAYA ACADEMY", "F2", 26, 514, 1.0, 0.92, 0.55);
        DrawCenteredText(sb, "CENTRE FOR COMPUTER & VOCATIONAL EXCELLENCE", "F1", 10, 492, 0.92, 0.95, 1.0);

        // Title badge
        DrawCenteredText(sb, "CERTIFICATE OF COMPLETION", "F2", 24, 428, 0.082, 0.118, 0.294);
        sb.AppendLine("0.851 0.624 0.145 rg 266 415 310 2.5 re f");

        // Meta top line (Certificate No & Issue Date)
        DrawLeftText(sb, $"Certificate No: {certificateNumber}", "F2", 10, 70, 392, 0.22, 0.27, 0.35);
        DrawRightText(sb, $"Issue Date: {DateTime.UtcNow.ToString("dd MMM yyyy", CultureInfo.InvariantCulture)}", "F2", 10, 772, 392, 0.22, 0.27, 0.35);

        // Body narrative
        DrawCenteredText(sb, "THIS IS TO PROUDLY CERTIFY THAT", "F1", 12, 354, 0.28, 0.32, 0.38);

        var studentDisplay = string.IsNullOrWhiteSpace(data.Title)
            ? data.StudentName.Trim()
            : $"{data.Title.Trim()} {data.StudentName.Trim()}";
        DrawCenteredText(sb, studentDisplay.ToUpperInvariant(), "F2", 22, 320, 0.72, 0.12, 0.30);

        if (!string.IsNullOrWhiteSpace(data.FatherName))
        {
            DrawCenteredText(sb, $"Son / Daughter / Ward of {data.FatherName.Trim()}", "F3", 12, 294, 0.22, 0.27, 0.35);
        }

        DrawCenteredText(sb, "has successfully completed the prescribed academic curriculum and evaluation for", "F1", 12, 264, 0.20, 0.24, 0.32);

        var courseLine = string.IsNullOrWhiteSpace(data.CourseCode)
            ? (data.CourseName ?? "Certified Course")
            : $"{data.CourseName} ({data.CourseCode})";
        DrawCenteredText(sb, courseLine, "F2", 17, 236, 0.082, 0.118, 0.294);

        var detailsLine = $"Study Center: {data.BranchName} ({data.BranchCode})" +
                          (data.DurationMonths.HasValue ? $"   |   Duration: {data.DurationMonths} Months" : "") +
                          (!string.IsNullOrWhiteSpace(gradeOrNote) ? $"   |   Performance: {gradeOrNote.Trim()}" : "");
        DrawCenteredText(sb, detailsLine, "F1", 11, 208, 0.22, 0.27, 0.35);

        var idLine = $"Admission No: {data.AdmissionNumber}" +
                     (!string.IsNullOrWhiteSpace(data.RegistrationNumber) ? $"   |   Redg No: {data.RegistrationNumber}" : "") +
                     (data.AdmissionDate.HasValue ? $"   |   Enrolled: {data.AdmissionDate.Value:dd MMM yyyy}" : "");
        DrawCenteredText(sb, idLine, "F1", 10, 188, 0.35, 0.40, 0.48);

        // Center Scannable QR Code Box + Verification Key below QR
        var matrix = QrMatrixEncoder.Encode(verifyUrl);
        var qrModules = matrix.GetLength(0);
        const double qrDrawSize = 68.0;
        const double quietPadding = 6.0;
        const double boxSize = qrDrawSize + quietPadding * 2;
        const double qrCenterX = 421.0;
        const double boxX = qrCenterX - boxSize / 2.0;
        const double boxY = 78.0;

        DrawCenteredAtX(sb, "SCAN QR TO VERIFY", "F2", 7.5, qrCenterX, boxY + boxSize + 5, 0.082, 0.118, 0.294);

        sb.AppendLine(CultureInfo.InvariantCulture, $"1 1 1 rg {boxX:0.##} {boxY:0.##} {boxSize:0.##} {boxSize:0.##} re f");
        sb.AppendLine(CultureInfo.InvariantCulture, $"0.082 0.118 0.294 RG 1.2 w {boxX:0.##} {boxY:0.##} {boxSize:0.##} {boxSize:0.##} re S");

        var modSize = qrDrawSize / qrModules;
        var originX = boxX + quietPadding;
        var originYTop = boxY + quietPadding + qrDrawSize;
        sb.AppendLine("0 0 0 rg");
        for (var r = 0; r < qrModules; r++)
        {
            for (var c = 0; c < qrModules; c++)
            {
                if (!matrix[r, c]) continue;
                var rx = originX + c * modSize;
                var ry = originYTop - (r + 1) * modSize;
                sb.AppendLine(CultureInfo.InvariantCulture, $"{rx:0.###} {ry:0.###} {modSize:0.###} {modSize:0.###} re f");
            }
        }

        // Key printed clearly right below the QR code
        DrawCenteredAtX(sb, $"Key: {verificationKey}", "F2", 8.5, qrCenterX, boxY - 12, 0.72, 0.12, 0.30);

        // Left & Right signature lines flanking the QR code box
        sb.AppendLine("0.082 0.118 0.294 RG 1.2 w 90 92 m 270 92 l S 572 92 m 752 92 l S");
        DrawCenteredAtX(sb, "Center Coordinator", "F2", 10, 180, 74, 0.15, 0.18, 0.25);
        DrawCenteredAtX(sb, "Authorized Signatory / Director", "F2", 10, 662, 74, 0.15, 0.18, 0.25);

        var contentBytes = Encoding.ASCII.GetBytes(sb.ToString());

        using var ms = new MemoryStream();
        WriteAscii(ms, "%PDF-1.4\n");

        var offsets = new List<long> { 0 };
        void AddObj(string body)
        {
            offsets.Add(ms.Position);
            WriteAscii(ms, $"{offsets.Count - 1} 0 obj\n{body}\nendobj\n");
        }

        AddObj("<< /Type /Catalog /Pages 2 0 R >>");
        AddObj("<< /Type /Pages /Kids [3 0 R] /Count 1 >>");
        AddObj("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] /Contents 4 0 R /Resources << /Font << /F1 5 0 R /F2 6 0 R /F3 7 0 R >> >> >>");

        offsets.Add(ms.Position);
        WriteAscii(ms, $"4 0 obj\n<< /Length {contentBytes.Length} >>\nstream\n");
        ms.Write(contentBytes, 0, contentBytes.Length);
        WriteAscii(ms, "\nendstream\nendobj\n");

        AddObj("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>");
        AddObj("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>");
        AddObj("<< /Type /Font /Subtype /Type1 /BaseFont /Times-Italic >>");

        var xrefStart = ms.Position;
        WriteAscii(ms, $"xref\n0 {offsets.Count}\n0000000000 65535 f \n");
        for (var i = 1; i < offsets.Count; i++)
        {
            WriteAscii(ms, $"{offsets[i]:D10} 00000 n \n");
        }
        WriteAscii(ms, $"trailer\n<< /Size {offsets.Count} /Root 1 0 R >>\nstartxref\n{xrefStart}\n%%EOF\n");
        return ms.ToArray();
    }

    private static void DrawCenteredText(StringBuilder sb, string text, string font, double size, double y, double r, double g, double b) =>
        DrawCenteredAtX(sb, text, font, size, 421, y, r, g, b);

    private static void DrawCenteredAtX(StringBuilder sb, string text, string font, double size, double centerX, double y, double r, double g, double b)
    {
        var safe = EscapePdf(text);
        var estWidth = EstimateWidth(safe, font, size);
        var x = Math.Max(52, centerX - estWidth / 2.0);
        DrawLeftText(sb, safe, font, size, x, y, r, g, b, alreadyEscaped: true);
    }

    private static void DrawRightText(StringBuilder sb, string text, string font, double size, double rightX, double y, double r, double g, double b)
    {
        var safe = EscapePdf(text);
        var estWidth = EstimateWidth(safe, font, size);
        var x = Math.Max(52, rightX - estWidth);
        DrawLeftText(sb, safe, font, size, x, y, r, g, b, alreadyEscaped: true);
    }

    private static double EstimateWidth(string text, string font, double size)
    {
        var boldBoost = font == "F2" ? 1.05 : 1.0;
        var sum = 0.0;
        foreach (var ch in text)
        {
            if (ch is 'i' or 'l' or 'I' or '.' or ',' or ':' or '|' or ' ') sum += 0.28;
            else if (ch is 'W' or 'M' or 'm' or 'w') sum += 0.85;
            else if (char.IsUpper(ch)) sum += 0.68;
            else if (char.IsDigit(ch)) sum += 0.56;
            else sum += 0.50;
        }
        return sum * size * boldBoost;
    }

    private static void DrawLeftText(StringBuilder sb, string text, string font, double size, double x, double y, double r, double g, double b, bool alreadyEscaped = false)
    {
        var escaped = alreadyEscaped ? text : EscapePdf(text);
        sb.Append(CultureInfo.InvariantCulture, $"BT /{font} {size:0.##} Tf {r:0.###} {g:0.###} {b:0.###} rg {x:0.##} {y:0.##} Td ({escaped}) Tj ET\n");
    }

    private static string EscapePdf(string input)
    {
        var sb = new StringBuilder(input.Length);
        foreach (var ch in input)
        {
            if (ch > 126 || ch < 32) continue;
            if (ch is '\\' or '(' or ')') sb.Append('\\');
            sb.Append(ch);
        }
        return sb.ToString();
    }

    private static void WriteAscii(MemoryStream ms, string s)
    {
        var bytes = Encoding.ASCII.GetBytes(s);
        ms.Write(bytes, 0, bytes.Length);
    }
}

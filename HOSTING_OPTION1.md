# Free Hosting Guide — Option 1 (MonsterASP.NET + Vercel / Cloudflare Pages)

## 1. Create the Free Database & Run SQL Setup (MonsterASP.NET)
1. Sign up for a free **MonsterASP.NET** account and create a **Website** (`.NET 9`) + a **free MS SQL Database**.
2. Copy the database connection details (**Server Host**, **Database Name**, **Username**, **Password**) from your MonsterASP.NET control panel.
3. Connect to that database using **SSMS**, **Azure Data Studio**, or the MonsterASP Web SQL Query tool, and execute the generated combined script:
   - `database\DEPLOY_ALL_MONSTERASP.sql`
   *(Or run scripts `01_GyanodayaAcademy.sql` through `25_AdmissionAndMonthlyAmount.sql` in numeric order after removing `USE GyanodayaAcademy;`.)*

## 2. Configure Production Settings & Publish the .NET 9 API
1. Edit `Gyanodaya.API\appsettings.Production.json`:
   - Set `ConnectionStrings:Gyanodaya` to your MonsterASP SQL Server connection string.
   - Replace `Jwt:SigningKey` with a strong random secret (64+ characters).
   - Set `Cors:ApprovedOrigins` to your deployed frontend URL (e.g. `https://gyanodaya-academy.vercel.app`).
2. Run the packaging script from `D:\AMS`:
   ```powershell
   .\publish-option1.ps1
   ```
   This builds `publish\api\` and `publish\gyanodaya-api.zip`.
3. Upload the contents of `publish\api\` (or deploy `publish\gyanodaya-api.zip`) to your MonsterASP.NET site's `wwwroot` via **File Manager** or **FTP/WebDeploy**.
4. Verify your API responds at: `https://YOUR-SITE.runasp.net/api/v1/public/home`.

## 3. Deploy the Frontend for Free (Vercel or Cloudflare Pages)
### Using Vercel (Free)
1. Push `D:\AMS` to GitHub (or deploy directly with `npx vercel` inside `D:\AMS\Gyanodaya.Web`).
2. In **Vercel -> New Project**:
   - **Root Directory:** `Gyanodaya.Web`
   - **Framework Preset:** `Vite`
   - **Build Command:** `npm run build`
   - **Output Directory:** `dist`
   - **Environment Variable:** `VITE_API_URL` = `https://YOUR-SITE.runasp.net` (no trailing slash)
3. Deploy! Then copy your Vercel URL (e.g. `https://your-app.vercel.app`) back into `Cors:ApprovedOrigins` inside `appsettings.Production.json` on MonsterASP (or set `CORS_ORIGINS=https://your-app.vercel.app`) and restart the MonsterASP app.

### Using Cloudflare Pages (Free Alternative)
- **Root Directory:** `Gyanodaya.Web`
- **Build Command:** `npm run build`
- **Build Output Directory:** `dist`
- **Environment Variable:** `VITE_API_URL` = `https://YOUR-SITE.runasp.net`

## 4. First Login Security Check
- Log in using the seeded Super Admin account, change its password immediately, and test:
  - Public Landing Page + Offers/Notifications toggle
  - QR / Key Certificate verification (`/?verify=...`)
  - Student Registration + Admission Amount / Monthly Amount calculation

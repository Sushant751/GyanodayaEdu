# Gyanodaya Academy

An institute management system MVP built with an ASP.NET Core three-tier API and a React JSX dashboard.

## Projects

- `Gyanodaya.API` - REST API, JWT authentication, Swagger, CORS, and Serilog
- `Gyanodaya.Business` - Authentication DTOs and business services
- `Gyanodaya.Data` - Dapper repositories and SQL Server connection context
- `Gyanodaya.Web` - React JSX dashboard
- `database` - SQL Server schema and stored procedures

## Run the backend

1. Install SQL Server and execute `database/01_GyanodayaAcademy.sql`.
2. Execute `database/02_LoginAndRbacProcedures.sql`.
3. Execute `database/03_SeedSuperAdmin.sql`.
4. Execute `database/04_RoleManagement.sql` to install role-management procedures and grant the Super Admin role access to the page.
5. Execute `database/05_AcademicReadModels.sql` to add admissions and database-backed dashboard, student, and admissions queries.
6. Execute `database/06_StudentRegistration.sql` to add the registration form's database fields and transactional registration procedures.
7. Update `Gyanodaya.API/appsettings.json` with the SQL Server connection and a secure JWT key.
8. Run:

```powershell
dotnet run --project Gyanodaya.API
```

The API listens on the HTTPS/HTTP URLs shown in the console. Swagger is available in Development mode.

The registration form requires at least one active course in `dbo.Courses`; an active batch in `dbo.Batches` is optional. This project does not seed sample courses or include a course-management form/API yet. Data Protection keys are needed to decrypt protected Aadhaar and uploaded-file data later; keep the API's key store persistent and restricted to the API service identity, and back it up securely.

## Run the frontend

```powershell
cd Gyanodaya.Web
npm install
npm run dev
```

Open `http://localhost:5173`.

## Validation

- Backend: `dotnet build GyanodayaAcademy.sln`
- Frontend: `npm run build`

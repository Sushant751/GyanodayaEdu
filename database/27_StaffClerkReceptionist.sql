SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Ensure Staff, Clerk, and Receptionist roles exist and are active
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = N'Staff' AND IsDeleted = 0)
    INSERT dbo.Roles (RoleName, Description, IsSystemRole, IsActive)
    VALUES (N'Staff', N'Branch staff member for attendance, enquiries, registrations, and exams', 0, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = N'Clerk' AND IsDeleted = 0)
    INSERT dbo.Roles (RoleName, Description, IsSystemRole, IsActive)
    VALUES (N'Clerk', N'Office clerk for student registration, enquiries, records, and attendance', 0, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = N'Receptionist' AND IsDeleted = 0)
    INSERT dbo.Roles (RoleName, Description, IsSystemRole, IsActive)
    VALUES (N'Receptionist', N'Front desk receptionist for student enquiries and registration support', 0, 1);
ELSE
    UPDATE dbo.Roles SET IsActive = 1, UpdatedAt = SYSDATETIME() WHERE RoleName = N'Receptionist' AND IsDeleted = 0;
GO

-- 2. Grant baseline permissions for Staff, Clerk, and Receptionist (editable anytime in Role Management)
DECLARE @StaffRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Staff' AND IsDeleted = 0);
DECLARE @ClerkRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Clerk' AND IsDeleted = 0);
DECLARE @ReceptionistRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Receptionist' AND IsDeleted = 0);

-- Staff permissions: Dashboard, Enquiries, View Enquiry, Registration, View Registration, Attendance, Exams
IF @StaffRoleId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions (RoleId, PageId, PermissionId, IsGranted)
    SELECT @StaffRoleId, p.PageId, pm.PermissionId, 1
    FROM dbo.Pages p
    CROSS JOIN dbo.Permissions pm
    WHERE p.IsDeleted = 0 AND pm.IsDeleted = 0
      AND (
          (p.RoutePath IN (N'/dashboard', N'/enquiries/view', N'/students') AND pm.PermissionName = N'View')
          OR (p.RoutePath IN (N'/enquiries', N'/registration') AND pm.PermissionName IN (N'View', N'Add', N'Edit'))
          OR (p.RoutePath IN (N'/attendance', N'/exams') AND pm.PermissionName IN (N'View', N'Add', N'Edit'))
      )
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @StaffRoleId AND rp.PageId = p.PageId AND rp.PermissionId = pm.PermissionId
      );
END;

-- Clerk permissions: Dashboard, Enquiries, View Enquiry, Registration, View Registration, Attendance
IF @ClerkRoleId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions (RoleId, PageId, PermissionId, IsGranted)
    SELECT @ClerkRoleId, p.PageId, pm.PermissionId, 1
    FROM dbo.Pages p
    CROSS JOIN dbo.Permissions pm
    WHERE p.IsDeleted = 0 AND pm.IsDeleted = 0
      AND (
          (p.RoutePath = N'/dashboard' AND pm.PermissionName = N'View')
          OR (p.RoutePath IN (N'/enquiries', N'/enquiries/view', N'/registration', N'/students', N'/attendance')
              AND pm.PermissionName IN (N'View', N'Add', N'Edit'))
      )
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @ClerkRoleId AND rp.PageId = p.PageId AND rp.PermissionId = pm.PermissionId
      );
END;

-- Receptionist permissions: Dashboard, Enquiries, View Enquiry, Registration, View Registration, Attendance (View)
IF @ReceptionistRoleId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions (RoleId, PageId, PermissionId, IsGranted)
    SELECT @ReceptionistRoleId, p.PageId, pm.PermissionId, 1
    FROM dbo.Pages p
    CROSS JOIN dbo.Permissions pm
    WHERE p.IsDeleted = 0 AND pm.IsDeleted = 0
      AND (
          (p.RoutePath IN (N'/dashboard', N'/enquiries/view', N'/students', N'/attendance') AND pm.PermissionName = N'View')
          OR (p.RoutePath IN (N'/enquiries', N'/registration') AND pm.PermissionName IN (N'View', N'Add', N'Edit'))
      )
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = @ReceptionistRoleId AND rp.PageId = p.PageId AND rp.PermissionId = pm.PermissionId
      );
END;

-- 3. Create ready-to-use Staff, Clerk, and Receptionist accounts assigned to Head Office (default password: ChangeMe!123)
DECLARE @DefaultBranchId bigint = (
    SELECT TOP 1 BranchId FROM dbo.Branches WHERE IsDeleted = 0 AND IsActive = 1
    ORDER BY CASE WHEN BranchCode = N'HO-001' THEN 0 ELSE 1 END, BranchId
);
DECLARE @SeedHash nvarchar(500) = N'AQAAAAIAAYagAAAAEIuF2kjGehCtKdoIYD6q6RavF97J3NLrS7OFf7TFpTxoZYGh8UeEKLSoxYa39wW3SQ==';

-- Staff account
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = N'staff' AND IsDeleted = 0)
BEGIN
    INSERT dbo.Users (BranchId, FullName, UserName, Email, PasswordHash, IsActive, IsLocked)
    VALUES (@DefaultBranchId, N'Academy Staff', N'staff', N'staff@gyanodaya.edu', @SeedHash, 1, 0);
END;
DECLARE @StaffUserId bigint = (SELECT TOP 1 UserId FROM dbo.Users WHERE UserName = N'staff' AND IsDeleted = 0);
IF @StaffUserId IS NOT NULL AND @StaffRoleId IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId = @StaffUserId AND RoleId = @StaffRoleId AND IsDeleted = 0)
    INSERT dbo.UserRoles (UserId, RoleId, BranchId) VALUES (@StaffUserId, @StaffRoleId, @DefaultBranchId);

-- Clerk account
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = N'clerk' AND IsDeleted = 0)
BEGIN
    INSERT dbo.Users (BranchId, FullName, UserName, Email, PasswordHash, IsActive, IsLocked)
    VALUES (@DefaultBranchId, N'Office Clerk', N'clerk', N'clerk@gyanodaya.edu', @SeedHash, 1, 0);
END;
DECLARE @ClerkUserId bigint = (SELECT TOP 1 UserId FROM dbo.Users WHERE UserName = N'clerk' AND IsDeleted = 0);
IF @ClerkUserId IS NOT NULL AND @ClerkRoleId IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId = @ClerkUserId AND RoleId = @ClerkRoleId AND IsDeleted = 0)
    INSERT dbo.UserRoles (UserId, RoleId, BranchId) VALUES (@ClerkUserId, @ClerkRoleId, @DefaultBranchId);

-- Receptionist account
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = N'receptionist' AND IsDeleted = 0)
BEGIN
    INSERT dbo.Users (BranchId, FullName, UserName, Email, PasswordHash, IsActive, IsLocked)
    VALUES (@DefaultBranchId, N'Front Desk Receptionist', N'receptionist', N'receptionist@gyanodaya.edu', @SeedHash, 1, 0);
END;
DECLARE @ReceptionistUserId bigint = (SELECT TOP 1 UserId FROM dbo.Users WHERE UserName = N'receptionist' AND IsDeleted = 0);
IF @ReceptionistUserId IS NOT NULL AND @ReceptionistRoleId IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId = @ReceptionistUserId AND RoleId = @ReceptionistRoleId AND IsDeleted = 0)
    INSERT dbo.UserRoles (UserId, RoleId, BranchId) VALUES (@ReceptionistUserId, @ReceptionistRoleId, @DefaultBranchId);
GO

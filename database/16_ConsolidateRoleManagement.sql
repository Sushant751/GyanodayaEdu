USE GyanodayaAcademy;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Deactivate separate /users page and consolidate into /admin/roles (Role Management)
UPDATE dbo.Pages
SET IsActive = 0, UpdatedAt = SYSDATETIME()
WHERE RoutePath = N'/users';

UPDATE dbo.Pages SET SortOrder = 1, IsActive = 1 WHERE RoutePath = N'/dashboard';
UPDATE dbo.Pages SET SortOrder = 2, IsActive = 1 WHERE RoutePath = N'/enquiries';
UPDATE dbo.Pages SET SortOrder = 3, IsActive = 1 WHERE RoutePath = N'/enquiries/view';
UPDATE dbo.Pages SET SortOrder = 4, IsActive = 1 WHERE RoutePath = N'/registration';
UPDATE dbo.Pages SET SortOrder = 5, IsActive = 1 WHERE RoutePath = N'/students';
UPDATE dbo.Pages SET SortOrder = 6, IsActive = 1 WHERE RoutePath = N'/masters';
UPDATE dbo.Pages SET SortOrder = 7, IsActive = 1 WHERE RoutePath = N'/admin/roles';

DECLARE @RoleAdminPageId bigint = (SELECT TOP 1 PageId FROM dbo.Pages WHERE RoutePath = N'/admin/roles' AND IsDeleted = 0);
DECLARE @AdminRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Admin' AND IsDeleted = 0);
DECLARE @FranchiseOwnerRoleId bigint = (SELECT TOP 1 RoleId FROM dbo.Roles WHERE RoleName = N'Franchise Owner' AND IsDeleted = 0);

IF @RoleAdminPageId IS NOT NULL
BEGIN
    INSERT dbo.RolePermissions(RoleId, PageId, PermissionId, IsGranted)
    SELECT r.RoleId, @RoleAdminPageId, pm.PermissionId, 1
    FROM dbo.Roles r
    JOIN dbo.Permissions pm ON pm.IsDeleted = 0 AND pm.PermissionName IN (N'View', N'Add', N'Edit')
    WHERE r.RoleId IN (@AdminRoleId, @FranchiseOwnerRoleId)
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions rp
          WHERE rp.RoleId = r.RoleId AND rp.PageId = @RoleAdminPageId AND rp.PermissionId = pm.PermissionId
      );
END;
GO

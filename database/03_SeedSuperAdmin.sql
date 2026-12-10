USE GyanodayaAcademy;
GO
-- Replace the hash below only when provisioning a real environment.
-- The password for this development seed is: ChangeMe!123
DECLARE @Hash nvarchar(500) =
N'AQAAAAIAAYagAAAAEIuF2kjGehCtKdoIYD6q6RavF97J3NLrS7OFf7TFpTxoZYGh8UeEKLSoxYa39wW3SQ==';

IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserName = N'superadmin')
BEGIN
    INSERT dbo.Users(FullName, UserName, Email, PasswordHash, IsActive, IsLocked)
    VALUES(N'Super Administrator', N'superadmin', N'admin@gyanodaya.local', @Hash, 1, 0);
END;

DECLARE @UserId bigint = (SELECT UserId FROM dbo.Users WHERE UserName=N'superadmin');
DECLARE @RoleId bigint = (SELECT RoleId FROM dbo.Roles WHERE RoleName=N'Super Admin');
IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId=@UserId AND RoleId=@RoleId)
    INSERT dbo.UserRoles(UserId, RoleId, BranchId, CreatedBy)
    VALUES(@UserId, @RoleId, NULL, @UserId);

INSERT dbo.Branches(BranchName, BranchCode, Address, IsActive)
SELECT N'Head Office', N'HO-001', N'Gyanodaya Academy Head Office', 1
WHERE NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchCode=N'HO-001');

UPDATE dbo.Users SET BranchId=(SELECT TOP 1 BranchId FROM dbo.Branches WHERE BranchCode=N'HO-001')
WHERE UserName=N'superadmin';
GO

using Microsoft.AspNetCore.Identity;

var hasher = new PasswordHasher<object>();
Console.Write(hasher.HashPassword(new object(), "ChangeMe!123"));

using System.Data.SqlClient;
using System.Data;

namespace Gyanodaya.Data;

public sealed class DapperContext
{
    private readonly string _connectionString;

    public DapperContext(string connectionString)
    {
        _connectionString = connectionString;
    }

    public IDbConnection CreateConnection() => new SqlConnection(_connectionString);
}

import java.nio.file.*;
import java.sql.*;
import java.time.OffsetDateTime;
import java.util.*;

final class Store implements AutoCloseable {
    private final Connection db;
    private static final List<String> TABLES = List.of("products","plans","requirements",
            "plan_requirements","employees","batches","samples","measurements","protocols");

    Store(Path file, boolean initialize) throws SQLException {
        if (!initialize && !Files.isRegularFile(file)) throw new IllegalArgumentException("Database not found");
        Properties settings = new Properties();
        settings.setProperty("foreign_keys","true");
        settings.setProperty("busy_timeout","5000");
        settings.setProperty("transaction_mode","IMMEDIATE");
        db = DriverManager.getConnection("jdbc:sqlite:" + file.toAbsolutePath(), settings);
        db.setAutoCommit(false);
    }

    void initialize(Path directory) throws Exception {
        try (Statement statement = db.createStatement()) {
            for (String script : List.of("schema.sql","seed.sql")) {
                // Bundled scripts contain no quoted semicolons. JDBC owns this transaction.
                for (String part : Files.readString(directory.resolve(script)).split(";")) {
                    String sql = part.strip();
                    if (!List.of("", "BEGIN", "COMMIT", "PRAGMA foreign_keys = ON").contains(sql))
                        statement.execute(sql);
                }
            }
        }
    }

    Map<String,Object> protocol(String batch) throws SQLException {
        Map<String,Object> data = new LinkedHashMap<>();
        try (Statement st = db.createStatement()) {
            for (String table : TABLES) {
                var rows = new ArrayList<Map<String,Object>>();
                String order = table.equals("plan_requirements") ? "plan_id, requirement_id" : "id";
                try (ResultSet rs = st.executeQuery("SELECT * FROM " + table + " ORDER BY " + order)) {
                    var meta = rs.getMetaData();
                    while (rs.next()) {
                        Map<String,Object> row = new LinkedHashMap<>();
                        for (int i = 1; i <= meta.getColumnCount(); i++)
                            row.put(meta.getColumnName(i), rs.getObject(i));
                        rows.add(row);
                    }
                }
                data.put(table, rows);
            }
        }
        return new ProtocolService(new Dataset(data)).makeProtocol(batch);
    }

    private void insert(String sql, Object... values) throws SQLException {
        try (var statement = db.prepareStatement(sql)) {
            for (int i = 0; i < values.length; i++) statement.setObject(i+1,values[i]);
            statement.executeUpdate();
        }
    }

    Map<String,Object> measure(String id, String sample, String rule, String employee,
                               double value, String unit, String time) throws SQLException {
        OffsetDateTime.parse(time);
        if (!Double.isFinite(value)) throw new IllegalArgumentException("Invalid measurement format");
        String batch;
        try (var query = db.prepareStatement("SELECT batch_id FROM samples WHERE id=?")) {
            query.setString(1,sample);
            try (var rows = query.executeQuery()) {
                if (!rows.next()) throw new IllegalArgumentException("Sample not found");
                batch = rows.getString(1);
            }
        }
        insert("INSERT INTO measurements(id,sample_id,requirement_id,employee_id,value,unit,measured_at) VALUES(?,?,?,?,?,?,?)",
                id,sample,rule,employee,value,unit,time);
        return protocol(batch);
    }

    Map<String,Object> approve(String batch, String employee, String id) throws SQLException {
        Object decision = protocol(batch).get("proposal");
        if ("incomplete".equals(decision)) throw new IllegalArgumentException("Incomplete batch");
        insert("INSERT INTO protocols(id,batch_id,employee_id,decision,approved_at) VALUES(?,?,?,?,?)",
                id,batch,employee,decision,OffsetDateTime.now().toString());
        return protocol(batch);
    }
    void commit() throws SQLException { db.commit(); }
    void rollback() throws SQLException { db.rollback(); }
    public void close() throws SQLException { db.close(); }
}

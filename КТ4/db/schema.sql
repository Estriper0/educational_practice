PRAGMA foreign_keys = ON;
BEGIN;

CREATE TABLE products (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    name TEXT NOT NULL CHECK (length(trim(name)) > 0)
) STRICT;

CREATE TABLE plans (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    name TEXT NOT NULL CHECK (length(trim(name)) > 0),
    revision TEXT NOT NULL CHECK (length(trim(revision)) > 0),
    document TEXT NOT NULL CHECK (length(trim(document)) > 0)
) STRICT;

CREATE TABLE requirements (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    name TEXT NOT NULL CHECK (length(trim(name)) > 0)
) STRICT;

CREATE TABLE plan_requirements (
    plan_id TEXT NOT NULL REFERENCES plans(id) ON DELETE RESTRICT CHECK (length(trim(plan_id)) > 0),
    requirement_id TEXT NOT NULL REFERENCES requirements(id) ON DELETE RESTRICT CHECK (length(trim(requirement_id)) > 0),
    lower REAL NOT NULL CHECK (abs(lower) <= 1.7976931348623157e308),
    upper REAL NOT NULL CHECK (abs(upper) <= 1.7976931348623157e308),
    unit TEXT NOT NULL CHECK (length(trim(unit)) > 0),
    PRIMARY KEY (plan_id, requirement_id),
    CHECK (lower <= upper)
) STRICT;

CREATE TABLE employees (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    name TEXT NOT NULL CHECK (length(trim(name)) > 0),
    role TEXT NOT NULL CHECK (length(trim(role)) > 0),
    CHECK (role IN ('operator', 'approver'))
) STRICT;

CREATE TABLE batches (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT CHECK (length(trim(product_id)) > 0),
    plan_id TEXT NOT NULL REFERENCES plans(id) ON DELETE RESTRICT CHECK (length(trim(plan_id)) > 0),
    number TEXT NOT NULL CHECK (length(trim(number)) > 0)
) STRICT;

CREATE TABLE samples (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    batch_id TEXT NOT NULL REFERENCES batches(id) ON DELETE RESTRICT CHECK (length(trim(batch_id)) > 0),
    number TEXT NOT NULL CHECK (length(trim(number)) > 0),
    UNIQUE (batch_id, number)
) STRICT;

CREATE TABLE measurements (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    sample_id TEXT NOT NULL REFERENCES samples(id) ON DELETE RESTRICT CHECK (length(trim(sample_id)) > 0),
    requirement_id TEXT NOT NULL REFERENCES requirements(id) ON DELETE RESTRICT CHECK (length(trim(requirement_id)) > 0),
    employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE RESTRICT CHECK (length(trim(employee_id)) > 0),
    value REAL NOT NULL CHECK (abs(value) <= 1.7976931348623157e308),
    unit TEXT NOT NULL CHECK (length(trim(unit)) > 0),
    measured_at TEXT NOT NULL CHECK (length(trim(measured_at)) > 0)
) STRICT;

CREATE TABLE protocols (
    id TEXT NOT NULL PRIMARY KEY CHECK (length(trim(id)) > 0),
    batch_id TEXT NOT NULL REFERENCES batches(id) ON DELETE RESTRICT CHECK (length(trim(batch_id)) > 0),
    employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE RESTRICT CHECK (length(trim(employee_id)) > 0),
    decision TEXT NOT NULL CHECK (length(trim(decision)) > 0),
    approved_at TEXT NOT NULL CHECK (length(trim(approved_at)) > 0),
    UNIQUE (batch_id),
    CHECK (decision IN ('accepted', 'rejected'))
) STRICT;

CREATE INDEX idx_measurement_pair ON measurements(sample_id, requirement_id);
CREATE INDEX idx_batch_plan ON batches(plan_id);
COMMIT;

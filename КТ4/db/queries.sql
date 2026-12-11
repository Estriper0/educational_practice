-- Покрытие плана: одна строка на ожидаемое измерение, включая пропуски.
SELECT b.id AS batch, s.id AS sample, r.requirement_id, COUNT(m.id) AS readings,
       CASE WHEN COUNT(m.id) <> 1 THEN 'missing_or_duplicate'
            WHEN m.unit <> r.unit OR m.value NOT BETWEEN r.lower AND r.upper THEN 'nonconformity'
            ELSE 'ok' END AS result
FROM batches b JOIN samples s ON s.batch_id = b.id
JOIN plan_requirements r ON r.plan_id = b.plan_id
LEFT JOIN measurements m ON m.sample_id = s.id AND m.requirement_id = r.requirement_id
GROUP BY b.id, s.id, r.requirement_id
ORDER BY b.id, s.id, r.requirement_id;

-- Сохранённые решения и ответственные сотрудники.
SELECT b.id, COALESCE(p.decision, 'awaiting_approval') AS status, e.name, p.approved_at
FROM batches b LEFT JOIN protocols p ON p.batch_id = b.id
LEFT JOIN employees e ON e.id = p.employee_id ORDER BY b.id;
PRAGMA foreign_key_check;

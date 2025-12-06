-- Function to get voter statistics (Total, Age Groups, Gender)
-- Returns a JSON object with the aggregated data

CREATE OR REPLACE FUNCTION get_voter_statistics()
RETURNS JSON
LANGUAGE plpgsql
AS $$
DECLARE
  total_count INTEGER;
  age_18_24 INTEGER;
  age_25_39 INTEGER;
  age_40_59 INTEGER;
  age_60_plus INTEGER;
  gender_male INTEGER;
  gender_female INTEGER;
  result JSON;
BEGIN
  -- Get Total Count
  SELECT COUNT(*) INTO total_count FROM voters;

  -- Get Age Groups
  SELECT COUNT(*) INTO age_18_24 FROM voters WHERE age >= 18 AND age <= 24;
  SELECT COUNT(*) INTO age_25_39 FROM voters WHERE age >= 25 AND age <= 39;
  SELECT COUNT(*) INTO age_40_59 FROM voters WHERE age >= 40 AND age <= 59;
  SELECT COUNT(*) INTO age_60_plus FROM voters WHERE age >= 60;

  -- Get Gender Distribution
  SELECT COUNT(*) INTO gender_male FROM voters WHERE gender IN ('M', 'Male');
  SELECT COUNT(*) INTO gender_female FROM voters WHERE gender IN ('F', 'Female');

  -- Construct JSON Result
  result := json_build_object(
    'total_voters', total_count,
    'age_groups', json_build_object(
      '18-24', age_18_24,
      '25-39', age_25_39,
      '40-59', age_40_59,
      '60+', age_60_plus
    ),
    'gender_groups', json_build_object(
      'Male', gender_male,
      'Female', gender_female
    )
  );

  RETURN result;
END;
$$;

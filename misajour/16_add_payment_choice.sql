-- Physio Balance — Add payment_choice column to reservations
-- =============================================

-- Add payment_choice column
ALTER TABLE physiobalance_reservations ADD COLUMN IF NOT EXISTS payment_choice TEXT DEFAULT 'deposit';

-- Add CHECK constraint for payment_choice
ALTER TABLE physiobalance_reservations DROP CONSTRAINT IF EXISTS reservations_payment_choice_check;
ALTER TABLE physiobalance_reservations ADD CONSTRAINT reservations_payment_choice_check 
  CHECK (payment_choice IN ('deposit', 'full'));

-- Verify column added
SELECT column_name, data_type, column_default 
FROM information_schema.columns 
WHERE table_name = 'physiobalance_reservations'AND column_name = 'payment_choice';

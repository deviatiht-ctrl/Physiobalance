-- Create profiles table
CREATE TABLE IF NOT EXISTS physiobalance_profiles (
  id UUID REFERENCES auth.users(id) PRIMARY KEY,
  role TEXT DEFAULT 'user',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create subscribers table
CREATE TABLE IF NOT EXISTS physiobalance_subscribers (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id)
);

-- Create posts table
CREATE TABLE IF NOT EXISTS physiobalance_posts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  type TEXT NOT NULL CHECK (type IN ('review', 'video')),
  content TEXT,
  video_url TEXT,
  caption TEXT,
  user_id UUID REFERENCES auth.users(id) NOT NULL,
  user_name TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  likes INTEGER DEFAULT 0
);

-- Create likes table
CREATE TABLE IF NOT EXISTS physiobalance_likes (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  post_id UUID REFERENCES physiobalance_posts(id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users(id) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(post_id, user_id)
);

-- Enable RLS
ALTER TABLE physiobalance_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_subscribers ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_likes ENABLE ROW LEVEL SECURITY;

-- Policies for profiles
CREATE POLICY "Users can view their own profile" ON physiobalance_profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON physiobalance_profiles
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admins can view all profiles" ON physiobalance_profiles
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM physiobalance_profiles
      WHERE id = auth.uid() AND role = 'admin')
  );

-- Policies for subscribers
CREATE POLICY "Anyone can view subscribers" ON physiobalance_subscribers
  FOR SELECT USING (true);

CREATE POLICY "Users can insert their own subscription" ON physiobalance_subscribers
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own subscription" ON physiobalance_subscribers
  FOR DELETE USING (auth.uid() = user_id);

-- Policies for posts
CREATE POLICY "Anyone can view posts" ON physiobalance_posts
  FOR SELECT USING (true);

CREATE POLICY "Authenticated users can insert posts" ON physiobalance_posts
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admins can delete posts" ON physiobalance_posts
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM physiobalance_profiles
      WHERE id = auth.uid() AND role = 'admin')
  );

-- Policies for likes
CREATE POLICY "Anyone can view likes" ON physiobalance_likes
  FOR SELECT USING (true);

CREATE POLICY "Authenticated users can insert likes" ON physiobalance_likes
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own likes" ON physiobalance_likes
  FOR DELETE USING (auth.uid() = user_id);

-- Function to update physiobalance_likes count
CREATE OR REPLACE FUNCTION physiobalance_update_likes_count()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE physiobalance_posts SET likes = likes + 1 WHERE id = NEW.post_id;
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE physiobalance_posts SET likes = likes - 1 WHERE id = OLD.post_id;
    RETURN OLD;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Trigger to update physiobalance_likes count
CREATE TRIGGER update_likes_count_trigger
  AFTER INSERT OR DELETE ON physiobalance_likes
  FOR EACH ROW EXECUTE FUNCTION physiobalance_update_likes_count();

-- Insert admin profile (replace with actual admin email)
-- Note: This should be done after user signs up
-- INSERT INTO physiobalance_profiles (id, role) VALUES ('admin-user-id', 'admin');

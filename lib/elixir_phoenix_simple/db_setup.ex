defmodule ElixirPhoenixSimple.DbSetup do
  @moduledoc """
  Database setup module to create necessary tables
  """

  def setup do
    db_path = System.get_env("DATABASE_PATH") || Path.join([File.cwd!(), "lisan_arab_merged.sqlite"])
    
    IO.puts("Setting up database at: #{db_path}")
    
    # Check if database file exists, if not copy from original location
    unless File.exists?(db_path) do
      original_db = Path.join([File.cwd!(), "lisan_arab_merged.sqlite"])
      if File.exists?(original_db) and db_path != original_db do
        IO.puts("Copying database from #{original_db} to #{db_path}")
        File.cp!(original_db, db_path)
      end
    end
    
    case Exqlite.Sqlite3.open(db_path) do
      {:ok, conn} ->
        try do
          # Create letter_meanings table
          create_letter_meanings = """
          CREATE TABLE IF NOT EXISTS letter_meanings (
              letter TEXT PRIMARY KEY,
              meanings TEXT,
              updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
              updated_by TEXT
          )
          """
          
          case Exqlite.Sqlite3.execute(conn, create_letter_meanings) do
            :ok -> IO.puts("✓ Created letter_meanings table")
            error -> IO.puts("Error creating letter_meanings: #{inspect(error)}")
          end
          
          # Create admin_audit_log table
          create_audit_log = """
          CREATE TABLE IF NOT EXISTS admin_audit_log (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              action TEXT NOT NULL,
              letter TEXT,
              old_meanings TEXT,
              new_meanings TEXT,
              admin_username TEXT NOT NULL,
              admin_ip TEXT,
              timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
          )
          """
          
          case Exqlite.Sqlite3.execute(conn, create_audit_log) do
            :ok -> IO.puts("✓ Created admin_audit_log table")
            error -> IO.puts("Error creating admin_audit_log: #{inspect(error)}")
          end
          
          # Check if letter_meanings is empty
          check_sql = "SELECT COUNT(*) FROM letter_meanings"
          case Exqlite.Sqlite3.prepare(conn, check_sql) do
            {:ok, statement} ->
              case Exqlite.Sqlite3.step(conn, statement) do
                {:row, [0]} ->
                  IO.puts("Inserting initial letter meanings...")
                  insert_initial_data(conn)
                {:row, [count]} ->
                  IO.puts("Letter meanings table already has #{count} entries")
                _ ->
                  :ok
              end
              Exqlite.Sqlite3.release(conn, statement)
            _ ->
              :ok
          end
          
          Exqlite.Sqlite3.close(conn)
          IO.puts("✓ Database setup complete!")
          :ok
        rescue
          e ->
            Exqlite.Sqlite3.close(conn)
            IO.puts("Error during setup: #{inspect(e)}")
            {:error, e}
        end
        
      error ->
        IO.puts("Failed to open database: #{inspect(error)}")
        {:error, error}
    end
  end
  
  defp insert_initial_data(conn) do
    letters = [
      {"ا", ~s(["الألف", "البداية", "الأصل"])},
      {"ب", ~s(["الباء", "البيت", "البناء"])},
      {"ت", ~s(["التاء", "التمام", "التكميل"])},
      {"ث", ~s(["الثاء", "الثبات", "الثقل"])},
      {"ج", ~s(["الجيم", "الجمع", "الجمال"])},
      {"ح", ~s(["الحاء", "الحياة", "الحرارة"])},
      {"خ", ~s(["الخاء", "الخير", "الخروج"])},
      {"د", ~s(["الدال", "الدلالة", "الدوام"])},
      {"ذ", ~s(["الذال", "الذكر", "الذهاب"])},
      {"ر", ~s(["الراء", "الرجوع", "الرحمة"])},
      {"ز", ~s(["الزاي", "الزيادة", "الزينة"])},
      {"س", ~s(["السين", "السير", "السلام"])},
      {"ش", ~s(["الشين", "الشمول", "الشدة"])},
      {"ص", ~s(["الصاد", "الصدق", "الصبر"])},
      {"ض", ~s(["الضاد", "الضوء", "الضرورة"])},
      {"ط", ~s(["الطاء", "الطهارة", "الطيب"])},
      {"ظ", ~s(["الظاء", "الظهور", "الظل"])},
      {"ع", ~s(["العين", "العلم", "العمل"])},
      {"غ", ~s(["الغين", "الغيب", "الغنى"])},
      {"ف", ~s(["الفاء", "الفتح", "الفضل"])},
      {"ق", ~s(["القاف", "القوة", "القدر"])},
      {"ك", ~s(["الكاف", "الكمال", "الكرم"])},
      {"ل", ~s(["اللام", "اللطف", "اللقاء"])},
      {"م", ~s(["الميم", "المعنى", "الملك"])},
      {"ن", ~s(["النون", "النور", "النصر"])},
      {"ه", ~s(["الهاء", "الهداية", "الهيبة"])},
      {"و", ~s(["الواو", "الوصل", "الوفاء"])},
      {"ي", ~s(["الياء", "اليقين", "اليسر"])}
    ]
    
    insert_sql = """
    INSERT OR IGNORE INTO letter_meanings (letter, meanings, updated_by) 
    VALUES (?, ?, 'system')
    """
    
    Enum.each(letters, fn {letter, meanings} ->
      case Exqlite.Sqlite3.prepare(conn, insert_sql) do
        {:ok, statement} ->
          case Exqlite.Sqlite3.bind(statement, [letter, meanings]) do
            :ok ->
              case Exqlite.Sqlite3.step(conn, statement) do
                :done -> IO.puts("  ✓ Inserted #{letter}")
                error -> IO.puts("  ✗ Error inserting #{letter}: #{inspect(error)}")
              end
            error ->
              IO.puts("  ✗ Bind error for #{letter}: #{inspect(error)}")
          end
          Exqlite.Sqlite3.release(conn, statement)
        error ->
          IO.puts("  ✗ Prepare error: #{inspect(error)}")
      end
    end)
  end
end
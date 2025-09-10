defmodule ElixirPhoenixSimple.LetterMeanings do
  @moduledoc """
  Manages Arabic letter meanings with audit logging
  """

  def get_db_path do
    System.get_env("DATABASE_PATH") || Path.join([File.cwd!(), "lisan_arab_merged.sqlite"])
  end

  def list_all_letters do
    db_path = get_db_path()
    
    case Exqlite.Sqlite3.open(db_path) do
      {:ok, conn} ->
        try do
          sql = """
          SELECT letter, meanings, updated_at, updated_by 
          FROM letter_meanings 
          ORDER BY letter
          """
          
          case Exqlite.Sqlite3.prepare(conn, sql) do
            {:ok, statement} ->
              results = fetch_all_letters(conn, statement)
              Exqlite.Sqlite3.release(conn, statement)
              Exqlite.Sqlite3.close(conn)
              {:ok, results}
            
            error ->
              Exqlite.Sqlite3.close(conn)
              {:error, error}
          end
        rescue
          e ->
            Exqlite.Sqlite3.close(conn)
            {:error, e}
        end
        
      error ->
        {:error, error}
    end
  end

  def get_letter_meanings(letter) do
    db_path = get_db_path()
    
    case Exqlite.Sqlite3.open(db_path) do
      {:ok, conn} ->
        try do
          sql = "SELECT meanings FROM letter_meanings WHERE letter = ?"
          
          case Exqlite.Sqlite3.prepare(conn, sql) do
            {:ok, statement} ->
              case Exqlite.Sqlite3.bind(statement, [letter]) do
                :ok ->
                  result = case Exqlite.Sqlite3.step(conn, statement) do
                    {:row, [meanings]} ->
                      case Jason.decode(meanings) do
                        {:ok, decoded} -> {:ok, decoded}
                        _ -> {:ok, []}
                      end
                    :done -> {:ok, []}
                    error -> {:error, error}
                  end
                  
                  Exqlite.Sqlite3.release(conn, statement)
                  Exqlite.Sqlite3.close(conn)
                  result
                
                error ->
                  Exqlite.Sqlite3.release(conn, statement)
                  Exqlite.Sqlite3.close(conn)
                  {:error, error}
              end
            
            error ->
              Exqlite.Sqlite3.close(conn)
              {:error, error}
          end
        rescue
          e ->
            Exqlite.Sqlite3.close(conn)
            {:error, e}
        end
        
      error ->
        {:error, error}
    end
  end

  def update_letter_meanings(letter, meanings, admin_username, admin_ip) do
    # Get old meanings for audit
    old_meanings = case get_letter_meanings(letter) do
      {:ok, meanings} -> Jason.encode!(meanings)
      _ -> nil
    end
    
    new_meanings_json = Jason.encode!(meanings)
    
    db_path = get_db_path()
    
    case Exqlite.Sqlite3.open(db_path) do
      {:ok, conn} ->
        try do
          # Start transaction
          Exqlite.Sqlite3.execute(conn, "BEGIN TRANSACTION")
          
          # Update letter meanings
          update_sql = """
          INSERT OR REPLACE INTO letter_meanings (letter, meanings, updated_at, updated_by)
          VALUES (?, ?, datetime('now'), ?)
          """
          
          case Exqlite.Sqlite3.prepare(conn, update_sql) do
            {:ok, update_stmt} ->
              case Exqlite.Sqlite3.bind(update_stmt, [letter, new_meanings_json, admin_username]) do
                :ok ->
                  case Exqlite.Sqlite3.step(conn, update_stmt) do
                    :done ->
                      Exqlite.Sqlite3.release(conn, update_stmt)
                      
                      # Log audit trail
                      audit_sql = """
                      INSERT INTO admin_audit_log (action, letter, old_meanings, new_meanings, admin_username, admin_ip)
                      VALUES (?, ?, ?, ?, ?, ?)
                      """
                      
                      case Exqlite.Sqlite3.prepare(conn, audit_sql) do
                        {:ok, audit_stmt} ->
                          case Exqlite.Sqlite3.bind(audit_stmt, [
                            "update_letter_meanings", 
                            letter, 
                            old_meanings, 
                            new_meanings_json, 
                            admin_username, 
                            admin_ip
                          ]) do
                            :ok ->
                              case Exqlite.Sqlite3.step(conn, audit_stmt) do
                                :done ->
                                  Exqlite.Sqlite3.release(conn, audit_stmt)
                                  Exqlite.Sqlite3.execute(conn, "COMMIT")
                                  Exqlite.Sqlite3.close(conn)
                                  {:ok, :updated}
                                
                                error ->
                                  Exqlite.Sqlite3.release(conn, audit_stmt)
                                  Exqlite.Sqlite3.execute(conn, "ROLLBACK")
                                  Exqlite.Sqlite3.close(conn)
                                  {:error, error}
                              end
                            
                            error ->
                              Exqlite.Sqlite3.release(conn, audit_stmt)
                              Exqlite.Sqlite3.execute(conn, "ROLLBACK")
                              Exqlite.Sqlite3.close(conn)
                              {:error, error}
                          end
                        
                        error ->
                          Exqlite.Sqlite3.execute(conn, "ROLLBACK")
                          Exqlite.Sqlite3.close(conn)
                          {:error, error}
                      end
                    
                    error ->
                      Exqlite.Sqlite3.release(conn, update_stmt)
                      Exqlite.Sqlite3.execute(conn, "ROLLBACK")
                      Exqlite.Sqlite3.close(conn)
                      {:error, error}
                  end
                
                error ->
                  Exqlite.Sqlite3.release(conn, update_stmt)
                  Exqlite.Sqlite3.execute(conn, "ROLLBACK")
                  Exqlite.Sqlite3.close(conn)
                  {:error, error}
              end
            
            error ->
              Exqlite.Sqlite3.execute(conn, "ROLLBACK")
              Exqlite.Sqlite3.close(conn)
              {:error, error}
          end
        rescue
          e ->
            Exqlite.Sqlite3.execute(conn, "ROLLBACK")
            Exqlite.Sqlite3.close(conn)
            {:error, e}
        end
        
      error ->
        {:error, error}
    end
  end

  def get_audit_log(limit \\ 50) do
    db_path = get_db_path()
    
    case Exqlite.Sqlite3.open(db_path) do
      {:ok, conn} ->
        try do
          sql = """
          SELECT action, letter, old_meanings, new_meanings, admin_username, admin_ip, timestamp
          FROM admin_audit_log 
          ORDER BY timestamp DESC
          LIMIT ?
          """
          
          case Exqlite.Sqlite3.prepare(conn, sql) do
            {:ok, statement} ->
              case Exqlite.Sqlite3.bind(statement, [limit]) do
                :ok ->
                  results = fetch_all_audit_logs(conn, statement)
                  Exqlite.Sqlite3.release(conn, statement)
                  Exqlite.Sqlite3.close(conn)
                  {:ok, results}
                
                error ->
                  Exqlite.Sqlite3.release(conn, statement)
                  Exqlite.Sqlite3.close(conn)
                  {:error, error}
              end
            
            error ->
              Exqlite.Sqlite3.close(conn)
              {:error, error}
          end
        rescue
          e ->
            Exqlite.Sqlite3.close(conn)
            {:error, e}
        end
        
      error ->
        {:error, error}
    end
  end

  defp fetch_all_letters(conn, statement, acc \\ []) do
    case Exqlite.Sqlite3.step(conn, statement) do
      {:row, [letter, meanings, updated_at, updated_by]} ->
        decoded_meanings = case Jason.decode(meanings) do
          {:ok, decoded} -> decoded
          _ -> []
        end
        
        entry = %{
          letter: letter,
          meanings: decoded_meanings,
          updated_at: updated_at,
          updated_by: updated_by
        }
        
        fetch_all_letters(conn, statement, [entry | acc])
        
      :done ->
        Enum.reverse(acc)
        
      {:error, reason} ->
        [{:error, reason}]
    end
  end

  defp fetch_all_audit_logs(conn, statement, acc \\ []) do
    case Exqlite.Sqlite3.step(conn, statement) do
      {:row, [action, letter, old_meanings, new_meanings, admin_username, admin_ip, timestamp]} ->
        entry = %{
          action: action,
          letter: letter,
          old_meanings: old_meanings,
          new_meanings: new_meanings,
          admin_username: admin_username,
          admin_ip: admin_ip,
          timestamp: timestamp
        }
        
        fetch_all_audit_logs(conn, statement, [entry | acc])
        
      :done ->
        Enum.reverse(acc)
        
      {:error, reason} ->
        [{:error, reason}]
    end
  end
end
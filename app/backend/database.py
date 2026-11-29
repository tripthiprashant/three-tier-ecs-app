import os
import json
import pymysql
import boto3
from botocore.exceptions import ClientError


class Database:
    def __init__(self):
        self.connection = None
        self.cursor = None

    def get_db_credentials(self):
        """
        Get database credentials from environment variables or AWS Secrets Manager
        """
        # First, try environment variables (for local development)
        db_host = os.getenv('DB_HOST')
        db_user = os.getenv('DB_USER')
        db_password = os.getenv('DB_PASSWORD')
        db_name = os.getenv('DB_NAME')
        db_port = int(os.getenv('DB_PORT', 3306))

        # If DB_HOST is not set, try AWS Secrets Manager
        secret_name = os.getenv('DB_SECRET_NAME')
        if not db_host and secret_name:
            try:
                session = boto3.session.Session()
                client = session.client(
                    service_name='secretsmanager',
                    region_name=os.getenv('AWS_REGION', 'us-east-1')
                )
                get_secret_value_response = client.get_secret_value(SecretId=secret_name)
                secret = json.loads(get_secret_value_response['SecretString'])
                
                db_host = secret.get('host')
                db_user = secret.get('username')
                db_password = secret.get('password')
                db_name = secret.get('dbname')
                db_port = int(secret.get('port', 3306))
            except ClientError as e:
                print(f"Error retrieving secret: {e}")
                raise

        if not all([db_host, db_user, db_password, db_name]):
            raise ValueError("Database credentials not found in environment variables or Secrets Manager")

        return {
            'host': db_host,
            'user': db_user,
            'password': db_password,
            'database': db_name,
            'port': db_port
        }

    def connect(self):
        """
        Establish database connection
        """
        try:
            credentials = self.get_db_credentials()
            self.connection = pymysql.connect(
                host=credentials['host'],
                user=credentials['user'],
                password=credentials['password'],
                database=credentials['database'],
                port=credentials['port'],
                cursorclass=pymysql.cursors.DictCursor,
                connect_timeout=10
            )
            self.cursor = self.connection.cursor()
            print(f"✓ Connected to database at {credentials['host']}")
            return True
        except Exception as e:
            print(f"✗ Database connection failed: {e}")
            raise

    def initialize_schema(self):
        """
        Create tasks table if it doesn't exist
        """
        try:
            create_table_query = """
            CREATE TABLE IF NOT EXISTS tasks (
                id INT AUTO_INCREMENT PRIMARY KEY,
                title VARCHAR(255) NOT NULL,
                description TEXT,
                status ENUM('pending', 'completed') DEFAULT 'pending',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX idx_status (status),
                INDEX idx_created_at (created_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
            """
            self.cursor.execute(create_table_query)
            self.connection.commit()
            print("✓ Database schema initialized")
            return True
        except Exception as e:
            print(f"✗ Schema initialization failed: {e}")
            raise

    def execute_query(self, query, params=None):
        """
        Execute a query and return results
        """
        try:
            self.cursor.execute(query, params or ())
            self.connection.commit()
            return self.cursor.fetchall()
        except Exception as e:
            self.connection.rollback()
            print(f"Query error: {e}")
            raise

    def get_all_tasks(self):
        """
        Retrieve all tasks
        """
        query = "SELECT * FROM tasks ORDER BY created_at DESC"
        return self.execute_query(query)

    def create_task(self, title, description):
        """
        Create a new task
        """
        query = "INSERT INTO tasks (title, description, status) VALUES (%s, %s, 'pending')"
        self.execute_query(query, (title, description))
        return self.cursor.lastrowid

    def update_task_status(self, task_id, status):
        """
        Update task status
        """
        if status not in ['pending', 'completed']:
            raise ValueError("Invalid status. Must be 'pending' or 'completed'")
        
        query = "UPDATE tasks SET status = %s WHERE id = %s"
        result = self.execute_query(query, (status, task_id))
        return self.cursor.rowcount > 0

    def delete_task(self, task_id):
        """
        Delete a task
        """
        query = "DELETE FROM tasks WHERE id = %s"
        self.execute_query(query, (task_id,))
        return self.cursor.rowcount > 0

    def close(self):
        """
        Close database connection
        """
        if self.cursor:
            self.cursor.close()
        if self.connection:
            self.connection.close()
        print("✓ Database connection closed")

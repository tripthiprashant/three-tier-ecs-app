import os
from flask import Flask, request, jsonify
from flask_cors import CORS
from database import Database

app = Flask(__name__)

# Enable CORS for all origins (in production, restrict to ALB)
CORS(app)

# Initialize database
db = Database()

@app.before_request
def before_request():
    """
    Ensure database connection before each request
    """
    if not db.connection or not db.connection.open:
        try:
            db.connect()
        except Exception as e:
            return jsonify({'error': 'Database connection failed', 'details': str(e)}), 503


@app.route('/api/health', methods=['GET'])
def health_check():
    """
    Health check endpoint
    """
    try:
        # Test database connection
        db.cursor.execute("SELECT 1")
        db_status = "connected"
    except:
        db_status = "disconnected"
    
    return jsonify({
        'status': 'healthy',
        'service': 'task-manager-backend',
        'database': db_status
    }), 200


@app.route('/api/tasks', methods=['GET'])
def get_tasks():
    """
    Get all tasks
    """
    try:
        tasks = db.get_all_tasks()
        return jsonify({
            'success': True,
            'tasks': tasks,
            'count': len(tasks)
        }), 200
    except Exception as e:
        return jsonify({
            'success': False,
            'error': 'Failed to retrieve tasks',
            'details': str(e)
        }), 500


@app.route('/api/tasks', methods=['POST'])
def create_task():
    """
    Create a new task
    """
    try:
        data = request.get_json()
        
        # Validate input
        if not data or not data.get('title'):
            return jsonify({
                'success': False,
                'error': 'Task title is required'
            }), 400
        
        title = data.get('title', '').strip()
        description = data.get('description', '').strip()
        
        if len(title) > 255:
            return jsonify({
                'success': False,
                'error': 'Title must be less than 255 characters'
            }), 400
        
        # Create task
        task_id = db.create_task(title, description)
        
        return jsonify({
            'success': True,
            'message': 'Task created successfully',
            'task_id': task_id
        }), 201
    except Exception as e:
        return jsonify({
            'success': False,
            'error': 'Failed to create task',
            'details': str(e)
        }), 500


@app.route('/api/tasks/<int:task_id>', methods=['PATCH'])
def update_task(task_id):
    """
    Update task status
    """
    try:
        data = request.get_json()
        
        if not data or 'status' not in data:
            return jsonify({
                'success': False,
                'error': 'Status is required'
            }), 400
        
        status = data.get('status')
        
        if status not in ['pending', 'completed']:
            return jsonify({
                'success': False,
                'error': 'Invalid status. Must be pending or completed'
            }), 400
        
        success = db.update_task_status(task_id, status)
        
        if not success:
            return jsonify({
                'success': False,
                'error': 'Task not found'
            }), 404
        
        return jsonify({
            'success': True,
            'message': 'Task updated successfully'
        }), 200
    except Exception as e:
        return jsonify({
            'success': False,
            'error': 'Failed to update task',
            'details': str(e)
        }), 500


@app.route('/api/tasks/<int:task_id>', methods=['DELETE'])
def delete_task(task_id):
    """
    Delete a task
    """
    try:
        success = db.delete_task(task_id)
        
        if not success:
            return jsonify({
                'success': False,
                'error': 'Task not found'
            }), 404
        
        return jsonify({
            'success': True,
            'message': 'Task deleted successfully'
        }), 200
    except Exception as e:
        return jsonify({
            'success': False,
            'error': 'Failed to delete task',
            'details': str(e)
        }), 500


@app.errorhandler(404)
def not_found(error):
    return jsonify({
        'success': False,
        'error': 'Endpoint not found'
    }), 404


@app.errorhandler(500)
def internal_error(error):
    return jsonify({
        'success': False,
        'error': 'Internal server error'
    }), 500


if __name__ == '__main__':
    try:
        # Connect to database and initialize schema
        db.connect()
        db.initialize_schema()
        
        # Get port from environment or default to 5000
        port = int(os.getenv('PORT', 5000))
        
        print(f"🚀 Starting Flask backend on port {port}")
        
        # For local development
        app.run(host='0.0.0.0', port=port, debug=os.getenv('FLASK_ENV') == 'development')
    except Exception as e:
        print(f"Failed to start application: {e}")
        exit(1)

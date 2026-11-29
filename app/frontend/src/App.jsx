import { useState, useEffect } from 'react';
import './App.css';
import { healthCheck, getTasks, createTask, updateTaskStatus, deleteTask } from './api';

function App() {
  const [tasks, setTasks] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [formData, setFormData] = useState({
    title: '',
    description: '',
  });
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    checkBackendHealth();
    loadTasks();
  }, []);

  const checkBackendHealth = async () => {
    try {
      await healthCheck();
    } catch (err) {
      setError('Backend service is unavailable. Please check if the API is running.');
    }
  };

  const loadTasks = async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getTasks();
      setTasks(data.tasks || []);
    } catch (err) {
      setError(err.message || 'Failed to load tasks');
    } finally {
      setLoading(false);
    }
  };

  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({
      ...prev,
      [name]: value,
    }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    
    if (!formData.title.trim()) {
      alert('Please enter a task title');
      return;
    }

    try {
      setSubmitting(true);
      setError(null);
      await createTask(formData);
      setFormData({ title: '', description: '' });
      await loadTasks();
    } catch (err) {
      setError(err.message || 'Failed to create task');
    } finally {
      setSubmitting(false);
    }
  };

  const handleCompleteTask = async (taskId, currentStatus) => {
    try {
      setError(null);
      const newStatus = currentStatus === 'completed' ? 'pending' : 'completed';
      await updateTaskStatus(taskId, newStatus);
      await loadTasks();
    } catch (err) {
      setError(err.message || 'Failed to update task');
    }
  };

  const handleDeleteTask = async (taskId) => {
    if (!window.confirm('Are you sure you want to delete this task?')) {
      return;
    }

    try {
      setError(null);
      await deleteTask(taskId);
      await loadTasks();
    } catch (err) {
      setError(err.message || 'Failed to delete task');
    }
  };

  const totalTasks = tasks.length;
  const completedTasks = tasks.filter((task) => task.status === 'completed').length;
  const pendingTasks = tasks.filter((task) => task.status === 'pending').length;

  if (loading) {
    return (
      <div className="loading">
        <div className="loading-spinner"></div>
        <p>Loading tasks...</p>
      </div>
    );
  }

  return (
    <div className="app">
      <header className="header">
        <h1>📋 Task Manager</h1>
        <p>Three-Tier DevOps Application on AWS</p>
      </header>

      {error && (
        <div className="error">
          <h3>⚠️ Error</h3>
          <p>{error}</p>
          <button className="btn btn-primary" onClick={loadTasks} style={{ marginTop: '10px' }}>
            Retry
          </button>
        </div>
      )}

      <section className="dashboard">
        <h2>Dashboard</h2>
        <div className="stats">
          <div className="stat-card">
            <h3>{totalTasks}</h3>
            <p>Total Tasks</p>
          </div>
          <div className="stat-card">
            <h3>{pendingTasks}</h3>
            <p>Pending</p>
          </div>
          <div className="stat-card">
            <h3>{completedTasks}</h3>
            <p>Completed</p>
          </div>
        </div>
      </section>

      <section className="task-form">
        <h2>Create New Task</h2>
        <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label htmlFor="title">Task Title *</label>
            <input
              type="text"
              id="title"
              name="title"
              value={formData.title}
              onChange={handleInputChange}
              placeholder="Enter task title"
              required
              disabled={submitting}
            />
          </div>
          <div className="form-group">
            <label htmlFor="description">Description</label>
            <textarea
              id="description"
              name="description"
              value={formData.description}
              onChange={handleInputChange}
              placeholder="Enter task description (optional)"
              disabled={submitting}
            />
          </div>
          <button type="submit" className="btn btn-primary" disabled={submitting}>
            {submitting ? 'Creating...' : '✓ Create Task'}
          </button>
        </form>
      </section>

      <section className="task-list">
        <h2>All Tasks</h2>
        {tasks.length === 0 ? (
          <div className="empty-state">
            <svg
              xmlns="http://www.w3.org/2000/svg"
              fill="none"
              viewBox="0 0 24 24"
              stroke="currentColor"
            >
              <path
                strokeLinecap="round"
                strokeLinejoin="round"
                strokeWidth={2}
                d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2"
              />
            </svg>
            <p>No tasks yet. Create your first task above!</p>
          </div>
        ) : (
          <div className="tasks">
            {tasks.map((task) => (
              <div key={task.id} className={`task-card ${task.status}`}>
                <div className="task-header">
                  <h3 className="task-title">{task.title}</h3>
                  <span className={`task-status ${task.status}`}>
                    {task.status === 'completed' ? '✓ Completed' : '⏱ Pending'}
                  </span>
                </div>
                {task.description && (
                  <p className="task-description">{task.description}</p>
                )}
                <p className="task-meta">
                  Created: {new Date(task.created_at).toLocaleString()}
                </p>
                <div className="task-actions">
                  <button
                    className="btn btn-success"
                    onClick={() => handleCompleteTask(task.id, task.status)}
                  >
                    {task.status === 'completed' ? '↺ Mark Pending' : '✓ Mark Complete'}
                  </button>
                  <button
                    className="btn btn-danger"
                    onClick={() => handleDeleteTask(task.id)}
                  >
                    🗑 Delete
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
}

export default App;

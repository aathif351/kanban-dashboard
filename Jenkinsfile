
pipeline {
    agent any

    stages {
        stage('Checkout') {
            steps {
                echo 'Starting GitHub checkout...'

		git branch: 'main',
                    url: 'https://github.com/aathif351/kanban-dashboard.git'
            }
        }
    }
}

pipeline {
    agent any

    stages {
        stage('Checkout') {
		 steps {
			echo 'Starting GitHub checkout..'
			git branch: 'main',
				url: 'https://github.com/aathif351/kanban-dashboard.git'
            }
        }
	stage('build docker image'){
		steps {
			echo 'Building Docker Image..'
			sh 'docker build -t kanban-dashboard:$(git rev-parse --short HEAD) .'

	   }		
	}

    }
}

pipeline {
    agent any

    stages {
        stage('checkout') {
		 steps {
			echo 'Starting gitHub checkout..'
			git branch: 'main',
				url: 'https://github.com/aathif351/kanban-dashboard.git'
            }
        }
	stage('docker build + tag'){
		steps {
			echo 'Building Docker Image'
			sh 'docker build -t amed351/kanban-dashboard:$(git rev-parse --short HEAD) .'

	   }		
	}
	stage('registry login + push'){
		steps {
			echo 'Starting Docker Hub login and push'
			withCredentials([
				usernamePassword(
					credentialsId: 'docker-cred',
					usernameVariable: 'DOCKERHUB_USER',
					passwordVariable: 'DOCKERHUB_TOKEN'
				)
			])
			{
			sh '''
				set +x
				echo "$DOCKERHUB_TOKEN" | docker login --username "$DOCKERHUB_USER" --password-stdin
				docker push amed351/kanban-dashboard:$(git rev-parse --short HEAD)
				docker logout
			'''	   
			}
		echo 'Docker Image pushed successfully'		
	}
    }
  }
}

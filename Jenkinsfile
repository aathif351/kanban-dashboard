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
      stage('Deploy to EC2') {
		steps {
			echo 'Deploying application to EC2'
			sh '''
			set -e
			echo "Pulling image"
			docker pull amed351/kanban-dashboard:$(git rev-parse --short HEAD)
			docker rm -f kanban-app-previous 2>/dev/null || true
			if docker container inspect kanban-app >/dev/null 2>&1; then
				docker stop kanban-app
				docker rename kanban-app kanban-app-previous
			fi
			docker run -d \
				--name kanban-app \
				-p 80:80 \
				--restart unless-stopped \
				amed351/kanban-dashboard:$(git rev-parse --short HEAD)
				echo "Deployment command completed"
			'''
	}
     }
     stage('Health Check') {
		steps {
			echo 'Checking application health'
			sh '''
			set -e
			for i in $(seq 1 10); do
				if curl -fsS http://localhost/ > /dev/null; then
					echo "Application is responding successfully"
					exit 0
				fi
				echo "Attempt $i failed. Retrying in 5 seconds..."
				sleep 5
			done
			 echo "Health check failed"
			 exit 1
			'''
		}
     }
  }

post {
    failure {
        echo 'Pipeline failed. Starting rollback...'

        sh '''
            set +e
            if docker container inspect kanban-app-previous >/dev/null 2>&1; then
		docker rm -f kanban-app 2>/dev/null
                docker rename kanban-app-previous kanban-app
                docker start kanban-app
                echo "Rollback completed"
            else
                echo "No previous container available for rollback"
            fi
        '''
    }

    success {
        echo 'Pipeline completed successfully!'
    }
}

}

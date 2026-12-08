# day-to-day commands, so nobody has to remember docker flags
up:        ## start everything (after a reboot, or first time)
	docker compose up -d --build
down:      ## stop everything (data stays)
	docker compose down
ps:        ## what is running, and is it healthy
	docker compose ps
logs:      ## follow all logs
	docker compose logs -f --tail=100
reload:    ## apply Caddyfile changes without dropping connections
	docker compose exec caddy caddy reload --config /etc/caddy/Caddyfile
tunnel:    ## after editing cloudflared/config.yml
	docker compose restart cloudflared
check:     ## is the front door answering?
	curl -s -o /dev/null -w "apex %{http_code}\n" http://localhost:8080/ || true
backup:    ## copy every project's data volume to one tar.gz
	docker run --rm -v ainak_data:/data -v "$(PWD)/backups:/backup" alpine \
	  tar czf /backup/ainak-$$(date +%F).tar.gz -C /data .

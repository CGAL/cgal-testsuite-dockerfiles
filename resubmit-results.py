#!/usr/bin/env python3

import docker
from test_cgal import platform_from_container, handle_results
import cgal_docker_args
import cgal_release
from cgal_docker import TestsuiteError

parser = cgal_docker_args.parser()
args = parser.parse_args()

client=docker.APIClient(base_url=args.docker_url)

if not args.images:
    args.images = []
    for i in client.images(name='docker.io/cgal/testsuite-docker'):
        args.images.append(i['RepoTags'][0])

print(f"Using images {', '.join(args.images)}")
release = cgal_release.Release(args.testsuite, args.use_local, args.user, args.passwd)
print(f'Using release {release.version}')

for c in client.containers(filters={'status': 'exited'}):
    if c['Image'] not in args.images:
        continue
    container_id = c['Id']
    platform = platform_from_container(client, container_id)
    print(f'Resubmit results for platform {platform}')
    try:
        handle_results(client, container_id, args.upload_results, args.testresults,
                       release, args.tester)
    except TestsuiteError as e:
        print(f'  ERROR: {e}')

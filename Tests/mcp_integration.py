#!/usr/bin/env python3
"""Exercise the shipped executable over real stdio, without collecting system data."""
import json
import selectors
import subprocess
import sys
import time

binary = sys.argv[1]
process = subprocess.Popen([binary, '--mcp'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
selector = selectors.DefaultSelector()
selector.register(process.stdout, selectors.EVENT_READ)
checks = 0

def send(message):
    process.stdin.write((json.dumps(message) + '\n').encode())
    process.stdin.flush()

def response():
    assert selector.select(10), 'MCP response timed out'
    line = process.stdout.readline()
    assert line, 'MCP exited unexpectedly'
    return json.loads(line)

def call(method, params=None, request_id=1):
    send({'jsonrpc':'2.0','id':request_id,'method':method,'params':params or {}})
    result = response()
    assert result['id'] == request_id
    return result

def check(condition, label):
    global checks
    assert condition, label
    checks += 1

try:
    check('error' in call('tools/list'), 'pre-initialization tool access refused')
    init=call('initialize', {'protocolVersion':'2025-11-25', 'capabilities':{}, 'clientInfo':{'name':'integration-test','version':'1'}})
    check(init['result']['protocolVersion']=='2025-11-25', 'protocol initialized')
    send({'jsonrpc':'2.0','method':'notifications/initialized'})
    tools=call('tools/list')['result']['tools']
    check({t['name'] for t in tools}=={'sharing_status','read_snapshot'}, 'exactly two read-only tools')
    check(all(t['annotations']['readOnlyHint'] and not t['annotations']['destructiveHint'] for t in tools), 'read-only annotations')
    check('result' in call('ping'), 'ping supported')
    check('error' in call('tools/call', {'name':'read_snapshot','arguments':{'path':'/etc/passwd'}}), 'path input rejected')
    check('error' in call('tools/call', {'name':'run_command','arguments':{}}), 'command tool absent')
    check('error' in call('tools/call', {'name':'clear_cache','arguments':{}}), 'cleanup tool absent')
    check('error' in call('resources/read', {'uri':'file:///etc/passwd'}), 'file resource absent')
    process.stdin.write(b'x'*70_000+b'\n');process.stdin.flush()
    check('error' in response(), 'oversized message rejected')
    check('result' in call('ping'), 'parser recovers after oversized message')
    process.stdin.write(b'{broken json}\n');process.stdin.flush()
    check('error' in response(), 'invalid JSON rejected')
    check('result' in call('ping'), 'parser recovers after invalid JSON')
    send({'jsonrpc':'2.0','method':'notifications/cancelled','params':{'requestId':123,'reason':'test'}})
    check(call('ping', request_id=99)['id']==99, 'notifications produce no extra stdout')
    # Privacy defaults and expiry are tested with synthetic snapshots in test.sh.
    # Avoid reading a real user's opt-in snapshot from this automated test.
    started=time.monotonic()
    process.stdin.close()
    process.wait(timeout=5)
    check(process.returncode==0 and time.monotonic()-started<5, 'EOF cleanly stops companion')
    check(not process.stderr.read(), 'no startup chatter or diagnostics')
    print(f'{checks} MCP stdio integration checks passed; no sensors, network test or workload started')
finally:
    selector.close()
    if process.poll() is None:
        process.kill()
        process.wait()

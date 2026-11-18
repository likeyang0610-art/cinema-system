"""Create an isolated MySQL fixture, build/test, start backend, run HTTP demos.

Usage: python tools/run_qa.py [--skip-build] [--keep-db]
Set MVN_EXE / JAVA_EXE / MYSQL_EXE when executables are not on PATH.
Only databases created by this run with cinema_concert_qa_ prefix are cleaned up.
"""
from pathlib import Path
import argparse
import datetime as dt
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser()
parser.add_argument('--skip-build',action='store_true')
parser.add_argument('--keep-db',action='store_true')
parser.add_argument('--port',type=int,default=18081)
args=parser.parse_args()
def executable(env,name,fallback):
    value=os.environ.get(env) or shutil.which(name) or fallback
    if not Path(value).exists():raise RuntimeError(f'Set {env} to an installed {name} executable')
    return str(value)
mysql=executable('MYSQL_EXE','mysql','D:/MySQL/MySQL Server 8.0/bin/mysql.exe')
java=executable('JAVA_EXE','java','D:/jdk/jdk-21.0.5/bin/java.exe')
maven=executable('MVN_EXE','mvn','D:/IDEA JAVA/IntelliJ IDEA 2026.2.3/plugins/maven-plugin/lib/maven3/bin/mvn.cmd')
report_dir=ROOT/'docs/testing/results';report_dir.mkdir(parents=True,exist_ok=True)
temp=ROOT/'tmp';temp.mkdir(exist_ok=True)
mysql_args=[mysql,'-uroot','-h127.0.0.1','--default-character-set=utf8mb4']
db_name='cinema_concert_qa_'+dt.datetime.now().strftime('%Y%m%d%H%M%S%f')
assert db_name.startswith('cinema_concert_qa_') and db_name.replace('_','').isalnum()
def sql(text):
    result=subprocess.run(mysql_args,input=text,encoding='utf-8',capture_output=True)
    if result.returncode:raise RuntimeError(result.stderr)
created=False;backend=None;log=None
try:
    if not args.skip_build:
        command=[maven,'-f','backend/pom.xml','verify','--no-transfer-progress']
        if os.environ.get('MAVEN_SETTINGS'):command[1:1]=['-s',os.environ['MAVEN_SETTINGS']]
        subprocess.run(command,cwd=ROOT,check=True)
        subprocess.run(['npm','--prefix','frontend','run','build'],cwd=ROOT,check=True,shell=os.name=='nt')
    sql(f'CREATE DATABASE {db_name} CHARACTER SET utf8mb4;');created=True
    for filename in ['schema.sql','triggers_procedures.sql','data.sql','views.sql','concert_increment.sql','concert_increment.sql','refresh_demo_schedule.sql','concert_demo.sql']:
        sql(f'USE {db_name};\n'+(ROOT/'sql'/filename).read_text(encoding='utf-8-sig').replace('USE DB;',f'USE {db_name};'))
    log=(temp/'qa-backend.log').open('w',encoding='utf-8')
    backend=subprocess.Popen([java,'-jar',str(ROOT/'backend/target/cinema-backend-1.0.0.jar'),f'--server.port={args.port}','--server.address=127.0.0.1','--spring.config.name=application-example','--app.auth.secret=qa-only-isolated-test-secret',f'--spring.datasource.url=jdbc:mysql://127.0.0.1:3306/{db_name}?useSSL=false&allowPublicKeyRetrieval=true&characterEncoding=utf8&serverTimezone=Asia/Shanghai','--spring.datasource.username=root','--spring.datasource.password='],cwd=ROOT,stdout=log,stderr=subprocess.STDOUT)
    url=f'http://127.0.0.1:{args.port}/api'
    for attempt in range(160):
        if backend.poll() is not None:raise RuntimeError('Backend exited; inspect tmp/qa-backend.log')
        try:
            with urllib.request.urlopen(url+'/concerts',timeout=1) as response:
                if json.load(response)['code']==200:break
        except Exception:pass
        time.sleep(.25)
    else:raise RuntimeError('Backend readiness timed out')
    env=dict(os.environ,CONCERT_TEST_DB=db_name,CONCERT_TEST_URL=url,MYSQL_EXE=mysql,PYTHONIOENCODING='utf-8')
    results={}
    for filename,label in [('test_concert_workflow.py','integration'),('test_blackbox.py','blackbox')]:
        run=subprocess.run([sys.executable,str(ROOT/'tools'/filename)],cwd=ROOT,env=env,text=True,encoding='utf-8',capture_output=True,check=True)
        result=json.loads(run.stdout);results[label]=result['passed']
        (report_dir/(label+'.json')).write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    suite=ET.parse(ROOT/'backend/target/surefire-reports/TEST-com.cinema.service.OrderServiceWhiteBoxTest.xml').getroot()
    results['whitebox']={k:suite.attrib[k] for k in ['tests','failures','errors','skipped']}
    coverage=ROOT/'backend/target/site/jacoco/jacoco.xml'
    if coverage.exists():
        tree=ET.parse(coverage)
        order_class=tree.find(".//class[@name='com/cinema/service/OrderService']")
        results['orderServiceCoverage']={c.attrib['type']:{'covered':int(c.attrib['covered']),'missed':int(c.attrib['missed'])} for c in order_class.findall('counter')}
    results['executedAt']=dt.datetime.now(dt.timezone(dt.timedelta(hours=9))).isoformat()
    results['fixture']='isolated MySQL database; original DB untouched by tests'
    (report_dir/'summary.json').write_text(json.dumps(results,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(results,ensure_ascii=False,indent=2))
finally:
    if backend is not None:
        backend.terminate()
        try:backend.wait(timeout=10)
        except subprocess.TimeoutExpired:backend.kill();backend.wait()
    if log is not None:log.close()
    if created and not args.keep_db:sql(f'DROP DATABASE `{db_name}`;')
    elif created:print('Retained QA database:',db_name)


"""로컬 전용 통합 테스트. 실제 서버 JAR을 임시 포트로 띄우고 HTTP로 검증한다.

실행: server 폴더에서 bootJar 후  DB_PASSWORD=... python e2e/verify.py
개발 DB와 분리된 테스트 DB(기본 myeon_lab_e2e)를 사용하며, 실행마다 임의의 회원이 남는다.
"""
import http.cookiejar as cookies
import urllib.request as http, urllib.parse as url, urllib.error as error
import tempfile, base64, json, os, secrets, subprocess, time, socket
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

root = Path(__file__).resolve().parent.parent
jar = next((root/'build/libs').glob('*-SNAPSHOT.jar'))
db = os.environ.get('E2E_DB_URL','jdbc:mysql://localhost:3306/myeon_lab_e2e?createDatabaseIfNotExist=true')
with socket.socket() as sock:
    sock.bind(('127.0.0.1',0))
    port = sock.getsockname()[1]
base = f'http://127.0.0.1:{port}/api/'
photos = tempfile.TemporaryDirectory()
folder = Path(photos.name)
server = subprocess.Popen(['java','-jar',str(jar),f'--myeon.images.dir={folder}','--server.address=127.0.0.1',f'--server.port={port}',
    f'--spring.datasource.url={db}','--spring.jpa.show-sql=false'],
    stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)

def session():
    return http.build_opener(http.ProxyHandler({}),http.HTTPCookieProcessor(cookies.CookieJar()))

def call(client,method,path,status=200,data=None,csrf=True):
    headers={'Origin':'http://localhost:5173'}
    if method!='GET' and csrf:
        headers['X-CSRF-TOKEN']=call(client,'GET','auth/csrf')['token']
    if data is not None:
        if isinstance(data, tuple):
            filename, mime, content = data
            headers['Content-Type']='multipart/form-data; boundary=photoBoundary'
            data=(f'--photoBoundary\r\nContent-Disposition: form-data; name="file"; filename="{filename}"\r\n'
                  f'Content-Type: {mime}\r\n\r\n').encode()+content+b'\r\n--photoBoundary--\r\n'
        elif path=='auth/login':
            data=url.urlencode(data).encode()
        else:
            headers['Content-Type']='application/json'
            data=json.dumps(data).encode()
    try:
        res=client.open(http.Request(base+path,data,headers,method=method),timeout=10)
    except error.HTTPError as e:
        res=e
    assert res.code==status,(method,path,status,res.code)
    body=res.read()
    if body and status<300:
        if res.headers.get_content_type()=='image/jpeg':
            return body
        return json.loads(body)

def account():
    client=session()
    user=dict(username='test_'+secrets.token_hex(5),password=secrets.token_urlsafe(18),nickname='면연구원')
    call(client,'POST','auth/signup',400,{**user,'username':'?'})
    created=call(client,'POST','auth/signup',201,user)
    call(client,'POST','auth/signup',409,user)
    call(client,'POST','auth/login',401,{**user,'password':secrets.token_hex(16)})
    call(client,'POST','auth/login',200,user)
    assert call(client,'GET','auth/me')==created
    return client,created['id']

try:
    for i in range(90):
        if server.poll() is not None:
            raise RuntimeError('Server startup failed')
        try:
            call(session(),'GET','auth/csrf')
            break
        except error.URLError:
            time.sleep(.5)
    a,aid=account()
    call(a,'POST','auth/logout',204)
    call(a,'GET','auth/me',401)
    print('PASS signup, duplicate, validation, login, session, logout')
    a,aid=account()
    b,bid=account()
    data=dict(title='진한 라면',description='끓이기',cookingTime=4)
    call(session(),'POST','recipes',401,data)
    call(a,'POST','recipes',403,data,False)
    r=call(a,'POST','recipes',201,data)
    path='recipes/'+str(r['id'])
    assert r['memberId']==aid and r['author']=='면연구원'
    call(b,'PUT',path,403,data)
    call(b,'DELETE',path,403)
    call(a,'PUT',path,400,{**data,'cookingTime':0})
    call(a,'PUT',path,200,{**data,'title':'매운 라면'})
    assert call(a,'GET',path)['title']=='매운 라면'
    photo=path+'/image'
    png=base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=')
    upload=('dish.png','image/png',png)
    call(a,'GET',photo,404)
    call(session(),'PUT',photo,401,upload)
    call(a,'PUT',photo,403,upload,False)
    call(b,'PUT',photo,403,upload)
    call(a,'PUT',photo,204,upload)
    original=call(a,'GET',path)['imageKey']
    jpeg=call(session(),'GET',photo)
    assert jpeg.startswith(bytes([255,216])) and (folder/original).exists()
    assert any(item['id']==r['id'] and item['imageKey']==original for item in call(a,'GET','recipes'))
    call(a,'PUT',path,200,{**data,'title':'매운 라면'})
    assert call(a,'GET',path)['imageKey']==original
    call(b,'PUT',photo,403,upload)
    call(b,'DELETE',photo,403)
    for invalid in [('wrong.jpg','image/jpeg',png),('wrong.png','image/jpeg',png),
                    ('wrong.png','image/png',b'fake'),('truncated.png','image/png',png[:20]),('wrong.png','image/png',b'')]:
        call(a,'PUT',photo,400,invalid)
    call(a,'PUT',photo,413,('large.png','image/png',b'x'*(5242881)))
    assert call(a,'GET',photo)==jpeg and call(a,'GET',path)['imageKey']==original
    call(a,'PUT',photo,204,('dish.jpg','image/jpeg',jpeg))
    assert not (folder/original).exists() and len(list(folder.iterdir()))==1
    call(a,'DELETE',photo,204)
    call(a,'GET',photo,404)
    assert not any(folder.iterdir()) and call(a,'GET',path).get('imageKey') is None
    call(a,'PUT',photo,204,upload)
    print('PASS image upload, read, replace, delete, permissions, CSRF, size, format')
    for client in [a,a,b]:
        call(client,'PUT',path+'/like',204)
    assert call(a,'GET',path)['likes']==2
    for i in range(2):
        call(a,'DELETE',path+'/like',204)
    assert not call(a,'GET',path)['likedByMe']
    assert call(b,'GET',path)['likedByMe'] and call(b,'GET',path)['likes']==1
    print('PASS likes')
    # 서로 다른 회원 20명이 같은 글에 동시에 좋아요를 눌러도 합계가 정확해야 한다.
    crowd=[account()[0] for _ in range(20)]
    tokens=[call(c,'GET','auth/csrf')['token'] for c in crowd]
    def press(client,token):
        try:
            return client.open(http.Request(base+path+'/like',None,
                {'X-CSRF-TOKEN':token},method='PUT'),timeout=30).code
        except error.HTTPError as e:
            return e.code
    before=call(a,'GET',path)['likes']
    with ThreadPoolExecutor(20) as pool:
        codes=list(pool.map(press,crowd,tokens))
    after=call(a,'GET',path)['likes']
    assert codes==[204]*20 and after==before+20,(codes,before,after)
    print('PASS 20 concurrent likes')
    comments=path+'/comments'
    call(a,'POST',comments,400,dict(content=' '))
    call(a,'POST',comments,400,dict(content='a'*501))
    comment=call(b,'POST',comments,201,dict(content='추천'))
    item=comments+'/'+str(comment['id'])
    assert comment['memberId']==bid
    call(a,'PUT',item,403,dict(content='수정'))
    call(a,'DELETE',item,403)
    call(b,'DELETE','recipes/0/comments/'+str(comment['id']),404)
    call(b,'PUT',item,200,dict(content='수정'))
    assert call(a,'GET',comments)[0]['content']=='수정'
    call(b,'DELETE',item,204)
    assert call(a,'GET',comments)==[]
    call(b,'POST',comments,201,dict(content='삭제 연동'))
    print('PASS comments and ownership')
    for keyword in ['매운','면연구원']:
        rows=call(b,'GET','recipes?'+url.urlencode({'q':keyword}))
        assert any(row['id']==r['id'] and row['likedByMe'] for row in rows)
    assert call(a,'GET','recipes?q=zzzzz')==[]
    print('PASS search by title and author')
    call(a,'DELETE',path,204)
    call(a,'GET',path,404)
    assert not any(folder.iterdir())
    print('PASS recipe CRUD, CSRF, owner and non-owner')
finally:
    server.terminate()
    server.wait()
    photos.cleanup()

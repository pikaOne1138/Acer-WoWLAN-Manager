"""Read-only evidence reproduction, Python 3 standard library only."""
import hashlib, lzma, struct, sys, uuid, zipfile
from pathlib import Path
p=Path(sys.argv[1]); z=zipfile.ZipFile(p); cap=z.read(next(n for n in z.namelist() if n.endswith('/R01-A4.CAP')))
def sha(b): return hashlib.sha256(b).hexdigest()
assert sha(cap)=='f7c59cdc7aacc97b79e7c9f9e02ba72aab53e4d03e6cb43a594e5ca61bda7430', 'Different image; stop'
i=0xa90dc; assert cap[i:i+16]==uuid.UUID('ee4e5898-3914-4259-9d6e-dc7bd79403cf').bytes_le
size=int.from_bytes(cap[i-4:i-1],'little'); off=int.from_bytes(cap[i+16:i+18],'little')
b=lzma.decompress(cap[i-4+off:i-4+size],format=lzma.FORMAT_ALONE)
assert sha(b)=='7c00121d7bb4d27e52cad619e7ea44b994fadb35d2abcda7c9bba7715a44ae64'
v=0x139369; assert b[v:v+2]==bytes.fromhex('24 1f'); assert b[v+2:v+18]==uuid.UUID('4570B7F1-ADE8-4943-8DC3-406472842384').bytes_le
store,length=struct.unpack_from('<HH',b,v+18); assert (store,length)==(7,1729); assert b[v+22:v+31]==b'PchSetup\0'
print('CAP SHA256',sha(cap)); print('Decompressed SHA256',sha(b));print('PchSetup',store,length,'bytes')
# English string package; string IDs are 1-indexed.
p=0x16b674; end=p+int.from_bytes(b[p:p+3],'little'); p+=struct.unpack_from('<I',b,p+8)[0]; sid=1; strings={}
while p<end:
 t=b[p];p+=1
 if t==0:break
 if t==0x14:
  j=p
  while b[j:j+2]!=b'\0\0':j+=2
  strings[sid]=b[p:j].decode('utf-16le');p=j+2;sid+=1
 elif t==0x21:sid+=int.from_bytes(b[p:p+2],'little');p+=2
 elif t==0x22:sid+=b[p];p+=1
 elif t==0x20:
  strings[sid]=strings.get(int.from_bytes(b[p:p+2],'little'),'');sid+=1;p+=2
 else:raise ValueError(f'Unknown string block {t:x}')
for at,qid,offset,title in [(0x155b2e,0x958,14,'Wake on WLAN and BT Enable'),(0x155b57,0x959,15,'DeepSx Wake on WLAN and BT Enable')]:
 assert b[at:at+2]==bytes.fromhex('05 91'); prompt,helpid,q,vs,vo=struct.unpack_from('<HHHHH',b,at+2)
 assert (q,vs,vo)==(qid,7,offset) and strings[prompt]==title
 assert b[at+17:at+31]==bytes.fromhex('09 07 03 00 00 00 01 09 07 04 00 30 00 00')
 assert strings[3]=='Enabled' and strings[4]=='Disabled'
 print(f'{title}: QID={q:#x}, offset={vo:#x}, default=0; {strings[helpid]}')
cn=b.find(b'CNVW',0x71b440); assert cn==0x71b44d; d=b[cn:cn+0x10f]
assert bytes.fromhex('08 5f 41 44 52 0c 03 00 14 00') in d
assert bytes.fromhex('14 0f 5f 50 52 57 00 a4 47 50 52 57 0a 6d 0a 04') in d
assert bytes.fromhex('14 06 5f 44 53 57 03') in d
print('CNVW: _ADR=0x00140003; _PRW returns GPRW(0x6D, 0x04); _DSW has empty body.')
print('PASS: static evidence only. Live NVRAM, electrical power, and wake behavior untested.')

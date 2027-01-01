"""Create a fresh 8 MiB ext2 image for the Linux ext4 driver. Run in an empty directory."""
from struct import pack_into
import uuid,time
block_size = 1024
blocks = 8192
inodes = 512
inode_size = 256
inode_table = 5
root_data = inode_table + (inode_size * inodes) // block_size
raw = bytearray(block_size * blocks)
ts = int(time.time())
def put(offset, fields,*values):
    pack_into('<'+fields,raw,offset,*values)
sb=1024
free_blocks=blocks-root_data-1
put(sb,'13I', inodes, blocks, 0, free_blocks, inodes-10, 1, 0, 0, 8192, 8192, inodes, 0, ts)
put(sb+52,'5H',0,65535,0xef53,1,1)
put(sb+64,'4I',ts,0,0,1)
put(sb+84,'IHHIII',11, inode_size, 0, 0, 2, 3)
put(sb+104,'16s16s',uuid.uuid4().bytes,b'BLOODY_STATE')
put(sb+264,'I',ts)
put(2*block_size,'3I3H',3,4,inode_table,free_blocks,inodes-10,1)
def bitset(start,pos):
    raw[start*block_size+pos//8]|=1<<(pos%8)
for i in range(root_data): bitset(3,i)
bitset(3,8191)
for i in range(10): bitset(4,i)
for i in range(inodes,8192): bitset(4,i)
ip=inode_table*block_size+inode_size
put(ip,'2H5I2H3I',0o40755,0,1024,ts,ts,ts,0,0,2,2,0,0)
put(ip+40,'I',root_data)
root=root_data*block_size
put(root,'IHBB1s',2,12,1,2,b'.')
put(root+12,'IHBB2s',2,block_size-12,2,2,b'..')
for b, expected in [(3,free_blocks),(4,inodes-10)]:
    assert sum(8-n.bit_count() for n in raw[b*block_size:(b+1)*block_size])==expected
with open('empty.img', 'xb') as output:
    output.write(raw)

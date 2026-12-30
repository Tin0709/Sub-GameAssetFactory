"""Build an offline, clickable coverage layer over the Godot county view."""
from pathlib import Path
import json
import sys
from creek_grid import polygon, terrain_id
from creek_review import batch, notes


def render(root):
    marks=notes(root)
    entries=[]
    terrain={k: ('after' if (root/'after'/f'{k}.jpg').is_file() else 'T')
             for k in batch(root,'T') if (root/'T'/f'{k}.jpg').is_file()} if (root/'T.json').is_file() else {}
    for group in ['A','B']:
        for key,x,z,s in batch(root,group).values():
            tile=polygon(int(key[4:])-32//s, int(key[1:3])-40//s,s)
            poly=[[round(p+600,3),round(q+450,3)] for p,q in tile]
            state,comment,_=marks.get(key,('shot' if (root/group/f'{key}.jpg').exists() else 'todo','',''))
            angles=[view for view in ('back','night','outbreak','dawn','span') if (root/view/f'{key}.jpg').exists()]
            surface=terrain_id(key) if group=='A' else None
            terrain_photo=terrain[surface]+'/'+surface if surface in terrain else None
            entries.append([key,round(x,1),round(z,1),poly,state,comment,
                            (root/'after'/f'{key}.jpg').exists(),angles,terrain_photo])
    js=json.dumps(entries,ensure_ascii=False,separators=(',',':')).replace('<','\\u003c')
    (root/'Creek.html').write_text(PAGE.replace('/* DATA */',js),encoding='utf8')


PAGE="""<!DOCTYPE html><html lang="vi"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CP16 · The Creek</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#0f1b1d;color:#eff5ec;font:15px/1.45 "Segoe UI",sans-serif}
main{max-width:1700px;margin:auto;padding:2.4vw}header,nav,.info{display:flex;gap:12px;align-items:center;flex-wrap:wrap}
header{justify-content:space-between;margin-bottom:18px}small{font:600 12px monospace;color:#afd8c2;letter-spacing:1.4px}
h1,h2,p{margin:0}h1{font-size:clamp(20px,2vw,36px);letter-spacing:-.65px}nav{gap:5px}
button,input,a{font:inherit;color:inherit;background:#223437;border:1px solid #465956;border-radius:7px;text-decoration:none;padding:7px 12px}
button,a{cursor:pointer}input{width:8em}button:hover,a:hover,.on{color:#142528;background:#b9eed3}
section{display:grid;grid-template-columns:1.17fr 1fr;gap:2vw}svg,img{width:100%;display:block;border-radius:8px}
polygon{stroke:#142526;stroke-width:.8;fill-opacity:.28;cursor:pointer}polygon:hover,polygon.active{stroke:white;stroke-width:2.8;fill:#fff;fill-opacity:.5}
p,span{color:#c2d1cd}.info{margin:10px 0}.info i{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:6px}
aside{min-width:0}aside a{display:block;background:none;padding:0;margin-top:10px}aside a:hover{outline:2px solid #b9eed3}
#reason{padding:12px 0}#nums{color:#e3e9c4} #estimate{font-size:13px;color:#a8bcb3}
@media(max-width:940px){section{display:block}aside{margin:20px 0}}
</style><main><header><div><small>SYCAMORE FORK　/　CP16</small><h1>Kiểm tra toàn bản đồ</h1></div>
<nav><button id="A">A　24 × 20 m</button><button id="B">B　48 × 40 m</button>
<button id="opacity">Ẩn lưới</button></nav></header>
<section><div><svg id="board" viewBox="0 0 1200 900"><image x="-240" y="-22.5" width="1680" height="945" href="Creek.jpg"/>
<g id="layer"></g></svg><div class="info" id="legend"></div><p id="nums"></p></div>
<aside><nav><button id="prev" aria-label="Trước">←</button><button id="next" aria-label="Sau">→</button>
<input id="find" aria-label="Tìm mã ô" placeholder="A35_27"><button id="locate">Tìm</button>
<button id="open">Cần xem lại</button><button id="edits">Đã sửa</button></nav>
<div class="info"><h2 id="code"></h2><span id="where"></span></div>
<p id="estimate"></p><p id="reason"></p><nav id="nearby"></nav><div id="photos"></div></aside></section></main>
<script>
const all=/* DATA */, $=s=>document.getElementById(s);
const labels={todo:"Chưa chụp",shot:"Đã chụp",seen:"Đã xem",check:"Kiểm tra thêm",fix:"Cần sửa",verified:"Xác minh sau sửa",cleared:"Đã đối chiếu"};
const ink={todo:"#737c84",shot:"#5994d8",seen:"#43e6a0",check:"#ffc456",fix:"#ff5959",verified:"#62fff2",cleared:"#97c987"};
let data=[],current=0;
for(let s in labels)$("legend").innerHTML+='<span><i style="background:'+ink[s]+'"></i>'+labels[s]+'</span>';
function build(g){
 data=all.filter(e=>e[0][0]==g);
 for(const a of ["A","B"])$(a).classList.toggle("on",a==g);
 $("layer").innerHTML=data.map(([id,x,z,poly,status],n)=>'<polygon id="'+id+'" points="'+poly.join(" ")+'" fill="'+ink[status]+'" onclick="show('+n+')"><title>'+id+' · '+labels[status]+'</title></polygon>').join('');
 const count=x=>data.filter(d=>x.includes(d[4])).length;
 $("nums").textContent=data.length+" ô　·　"+(data.length-count(["todo"]))+" đã chụp　·　"+(data.length-count(["todo","shot"]))+" đã xem　·　"+count(["check","fix"])+" còn mở　·　"+count(["verified"])+" đã xác minh sau sửa";
}
function show(n){
 current=(n+data.length)%data.length;
 const [key,x,z,poly,s,note,after,angles,surface]=data[current];
 const row=+key.slice(1,3),col=+key.slice(4), related=$("nearby");
 related.replaceChildren(key[0]=="A"?"Xem ô lớn ":"Xem ô nhỏ ");
 function linkCell(g,r,c){
   const id=g+String(r).padStart(2,"0")+"_"+String(c).padStart(2,"0");
   if(!all.some(e=>e[0]===id))return;
   const b=document.createElement("button");b.textContent=id;b.onclick=()=>go(id);related.append(b);
 }
 if(key[0]==="A")linkCell("B",row>>1,col>>1);
 else for(let i=0;i<4;i++)linkCell("A",row*2+(i>>1),col*2+(i%2));
 document.querySelectorAll("polygon.active").forEach(p=>p.classList.remove("active"));
 let node=$(key);node.classList.add("active");$("layer").append(node);
 $("code").textContent=key;$("where").textContent="X "+x+" m　 Z "+z+" m　·　"+labels[s];
 $("estimate").textContent=(key[0]=="A"?"Góc chơi MD2":"Góc rộng sau lượt A")+"　/　15:30　/　1996　·　Bấm ảnh để xem bản gốc";
 $("reason").textContent=note;$("photos").replaceChildren();
 function photo(folder,label,id=key){let link=document.createElement("a");link.target="_blank";link.href=folder+"/"+id+".jpg";
 let im=new Image();im.alt=label;im.src=link.href;
 $("photos").append(label,link);link.append(im)}
 if(after)photo("after",s==="verified"?"Sau chỉnh sửa":"Kiểm tra vùng lân cận");
 if(s!="todo")photo(key[0],after?(key[0]==="A"?"Trước lượt A":"Trước lượt B"):"Ảnh khảo sát");
 const variants={span:"Nhìn ngang dưới thành cầu",back:"Góc đối diện",night:"21:00 · 1996",dawn:"06:30 · 1996",outbreak:"15:30 · Sau dịch"};
 for(const angle of angles)photo(angle,variants[angle]);
 if(surface){const [folder,id]=surface.split("/");photo(folder,"Địa hình 12:00 · "+id+" · nhóm 4 × 3 ô",id)}
 history.replaceState(null,"","#"+key);
}
function go(key){let id=all.find(e=>e[0]==key);if(!id)return;$("find").value="";
 if(!data.length||data[0][0][0]!=key[0])build(key[0]);show(data.indexOf(id))}
function skip(states){for(let i=1;i<=data.length;i++){let n=(i+current)%data.length;if(states.includes(data[n][4]))return show(n)}
 $("reason").textContent="Chưa có ô nào thuộc nhóm này trong lượt đã chọn."}
$("A").onclick=()=>go("A35_27");$("B").onclick=()=>go("B17_13");
$("prev").onclick=()=>show(current-1);$("next").onclick=()=>show(current+1);
$("locate").onclick=()=>go($("find").value.trim().toUpperCase());$("find").onchange=$("locate").onclick;
$("open").onclick=()=>skip(["check","fix"]);$("edits").onclick=()=>skip(["verified"]);
$("opacity").onclick=()=>{let hide=$("layer").style.display!="none";$("layer").style.display=hide?"none":"";$("opacity").textContent=hide?"Hiện lưới":"Ẩn lưới"};
document.onkeydown=e=>{if(e.target.tagName=="INPUT")return;if(e.key=="ArrowRight")show(current+1);if(e.key=="ArrowLeft")show(current-1)};
go(location.hash.slice(1));if(!data.length)go("A31_35")
</script></html>"""


if __name__=='__main__':
    render(Path(sys.argv[1]))

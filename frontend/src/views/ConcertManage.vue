<template>
  <div class="manage" v-loading="loading">
    <div class="workspace-head"><div><small>LIVE WORKSPACE</small><h1>{{ store.isAdmin ? '演出平台管理' : '入驻与演出工作台' }}</h1><p>{{ store.isAdmin ? '审核入驻申请，查看艺人授权与演出内容。' : '从公司入驻，到艺人授权，再到你的下一场演出。' }}</p></div><el-button @click="$router.push('/concerts')">查看演出大厅</el-button></div>
    <el-alert v-if="error" :title="error" type="error" show-icon :closable="false" />
    <el-tabs v-model="tab" class="workspace-tabs">
      <el-tab-pane :label="store.isAdmin ? '入驻审核' : '公司入驻'" name="agencies">
        <el-button v-if="!store.isAdmin && (!agencies.length || agencies[0].status==='REJECTED')" type="primary" @click="open('agency', agencies[0])">{{ agencies.length?'修改并重新申请':'申请经纪公司入驻' }}</el-button>
        <el-empty v-if="!agencies.length" description="暂无入驻申请。团队成员可直接在艺人和演出页查看获授权内容。" />
        <el-card v-for="a in agencies" :key="a.id" class="agency-card" shadow="never">
          <div class="row-head"><h2>{{ a.name }}</h2><el-tag :type="tagType(a.status)">{{ label(a.status) }}</el-tag></div>
          <el-descriptions :column="2" border><el-descriptions-item label="信用代码">{{ a.license_no }}</el-descriptions-item><el-descriptions-item label="负责人">{{ a.ownerUsername || store.user?.username }}</el-descriptions-item><el-descriptions-item label="联系人">{{ a.contact_name }}</el-descriptions-item><el-descriptions-item label="电话">{{ a.contact_phone }}</el-descriptions-item><el-descriptions-item label="审核意见" :span="2">{{ a.review_note || '暂无' }}</el-descriptions-item></el-descriptions>
          <div v-if="store.isAdmin && a.status==='PENDING'" class="actions"><el-button type="success" @click="review(a,true)">通过申请</el-button><el-button type="danger" plain @click="review(a,false)">驳回申请</el-button></div>
          <el-button v-if="a.status==='APPROVED'" class="next-step" @click="tab='artists'">管理艺人与团队 →</el-button>
        </el-card>
      </el-tab-pane>
      <el-tab-pane label="艺人与授权" name="artists">
        <el-button type="primary" :disabled="!approvedAgencies.length" @click="open('artist')">新增艺人</el-button>
        <el-empty v-if="!artists.length" description="暂无可管理艺人。公司通过审核后可新增艺人，团队账号需由负责人授权。" />
        <el-card v-for="a in artists" :key="a.id" shadow="never" class="artist-card"><div class="row-head"><div><h2>{{ a.name }}</h2><p>{{ a.agencyName }}</p></div><div v-if="isOwner(a)"><el-button @click="open('artist',a)">编辑资料</el-button><el-button type="primary" plain @click="grant(a)">授权团队账号</el-button></div></div><p>{{ a.introduction || '暂无艺人简介' }}</p><div class="members"><span>团队账号</span><el-tag v-for="m in a.members" :key="m.id" :closable="isOwner(a)" @close="revoke(a,m)">{{ m.username }}</el-tag><small v-if="!a.members.length">尚未授权，负责人可直接管理演出</small></div></el-card>
      </el-tab-pane>
      <el-tab-pane label="演出与票务" name="events">
        <el-button type="primary" :disabled="!eligibleArtists.length" @click="open('event')">创建演出</el-button>
        <el-empty v-if="!events.length" description="暂无演出。先创建演出，再配置场次与票档，最后发布。" />
        <el-card v-for="e in events" :key="e.id" shadow="never" class="show-card">
          <div class="row-head"><div><el-tag :type="tagType(e.status)">{{ label(e.status) }}</el-tag><h2>{{ e.title }}</h2><p>{{ e.artistName }} · {{ e.agencyName }}</p></div><div class="event-actions"><el-button @click="open('event',e)">编辑演出</el-button><el-button @click="open('session',null,e.id)">添加场次</el-button><el-button v-if="e.status!=='PUBLISHED'" type="success" @click="setStatus(e,'PUBLISHED')">发布演出</el-button><el-button v-else type="warning" @click="setStatus(e,'CLOSED')">停售下架</el-button><el-button v-if="e.status==='PUBLISHED'" text @click="$router.push(`/concerts/${e.id}`)">预览</el-button></div></div>
          <div v-for="s in e.sessions" :key="s.id" class="session-block"><div class="row-head"><div><strong>{{ formatDate(s.showTime) }} · {{ s.city }} / {{ s.venue }}</strong><p>售票 {{ formatDate(s.saleStart) }} — {{ formatDate(s.saleEnd) }} <el-tag size="small">{{ label(s.status) }}</el-tag></p></div><div><el-button size="small" @click="open('session',s,e.id)">编辑场次</el-button><el-button size="small" @click="open('tier',null,s.id)">新增票档</el-button></div></div>
            <el-table :data="s.tiers" size="small"><el-table-column prop="name" label="票档"/><el-table-column prop="price" label="票价（元）"/><el-table-column prop="capacity" label="总库存"/><el-table-column prop="remaining" label="余票"/><el-table-column label="已售 / 预占"><template #default="{row}">{{ row.capacity-row.remaining }}</template></el-table-column><el-table-column label="操作"><template #default="{row}"><el-button link type="primary" @click="open('tier',row,s.id)">编辑</el-button></template></el-table-column></el-table>
          </div><p v-if="!e.sessions.length" class="empty-note">尚未添加场次，配置场次和票档后才能发布。</p>
        </el-card>
      </el-tab-pane>
    </el-tabs>
    <el-dialog v-model="dialog" :title="dialogTitle" width="620px" :close-on-click-modal="false">
      <el-form label-position="top" @submit.prevent="save">
        <template v-if="kind==='agency'"><el-form-item label="公司名称"><el-input v-model="form.name" maxlength="100" /></el-form-item><el-form-item label="统一社会信用代码"><el-input v-model="form.licenseNo" maxlength="64" /></el-form-item><el-form-item label="联系人"><el-input v-model="form.contactName" maxlength="50" /></el-form-item><el-form-item label="联系电话"><el-input v-model="form.contactPhone" maxlength="30" /></el-form-item></template>
        <template v-if="kind==='artist'"><el-form-item v-if="!editingId" label="所属公司"><el-select v-model="parentId" style="width:100%"><el-option v-for="a in approvedAgencies" :key="a.id" :value="a.id" :label="a.name" /></el-select></el-form-item><el-form-item label="艺人名称"><el-input v-model="form.name" maxlength="100" /></el-form-item><el-form-item label="艺人简介"><el-input v-model="form.introduction" type="textarea" :rows="4" maxlength="2000" /></el-form-item></template>
        <template v-if="kind==='event'"><el-form-item label="所属艺人"><el-select v-model="form.artistId" :disabled="!!editingId" style="width:100%"><el-option v-for="a in eligibleArtists" :key="a.id" :value="a.id" :label="a.name" /></el-select></el-form-item><el-form-item label="演出名称"><el-input v-model="form.title" maxlength="150" /></el-form-item><el-form-item label="演出介绍"><el-input v-model="form.description" type="textarea" :rows="5" maxlength="10000" /></el-form-item><el-form-item label="海报地址（HTTPS，可不填）"><el-input v-model="form.posterUrl" maxlength="500" /></el-form-item></template>
        <template v-if="kind==='session'"><el-form-item label="城市"><el-input v-model="form.city" maxlength="50" /></el-form-item><el-form-item label="场馆"><el-input v-model="form.venue" maxlength="150" /></el-form-item><el-form-item label="开场时间"><el-date-picker v-model="form.showTime" type="datetime" value-format="YYYY-MM-DDTHH:mm:ss" style="width:100%" /></el-form-item><div class="date-pair"><el-form-item label="售票开始"><el-date-picker v-model="form.saleStart" type="datetime" value-format="YYYY-MM-DDTHH:mm:ss" /></el-form-item><el-form-item label="售票结束"><el-date-picker v-model="form.saleEnd" type="datetime" value-format="YYYY-MM-DDTHH:mm:ss" /></el-form-item></div><el-form-item label="场次状态"><el-radio-group v-model="form.status"><el-radio value="OPEN">正常售票</el-radio><el-radio value="CLOSED">停售</el-radio></el-radio-group></el-form-item><el-alert v-if="editingId" title="已有订单的场次不可更改时间、城市与场馆。" type="info" :closable="false" /></template>
        <template v-if="kind==='tier'"><el-form-item label="票档名称"><el-input v-model="form.name" maxlength="60" /></el-form-item><el-form-item label="票价（元）"><el-input-number v-model="form.price" :min="0.01" :max="100000" :precision="2" /></el-form-item><el-form-item label="总库存（含已售及预占）"><el-input-number v-model="form.capacity" :min="1" :max="1000000" :precision="0" /></el-form-item><el-alert v-if="editingId" title="已有订单的票档只能调整库存，且不能低于已售和预占数量。" type="info" :closable="false" /></template>
      </el-form>
      <template #footer><el-button @click="dialog=false">取消</el-button><el-button type="primary" :loading="saving" @click="save">{{ kind==='agency'?'提交申请':'保存' }}</el-button></template>
    </el-dialog>
  </div>
</template>
<script setup>
import { computed, onMounted, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { concertApi } from '../api/concert'
import { useUserStore } from '../stores/user'
const store=useUserStore(), loading=ref(false), error=ref(''), tab=ref('agencies'), agencies=ref([]), artists=ref([]), events=ref([]), dialog=ref(false), kind=ref('agency'), editingId=ref(null), parentId=ref(null), form=ref({}), saving=ref(false)
const approvedAgencies=computed(()=>agencies.value.filter(a=>a.status==='APPROVED'))
const eligibleArtists=computed(()=>artists.value.filter(a=>a.agencyStatus==='APPROVED'))
const isOwner=a=>store.isAdmin || Number(a.ownerId)===Number(store.user?.id)
const label=s=>({PENDING:'待审核',APPROVED:'已通过',REJECTED:'已驳回',DRAFT:'草稿',PUBLISHED:'已发布',CLOSED:'已停售',OPEN:'正常售票'}[s] || s)
const tagType=s=>({APPROVED:'success',PUBLISHED:'success',REJECTED:'danger',PENDING:'warning',CLOSED:'info',DRAFT:'info'}[s] || '')
const formatDate=v=>String(v || '').replace('T',' ').slice(0,16)
const dialogTitle=computed(()=>({agency:'经纪公司入驻申请',artist:editingId.value?'编辑艺人':'新增艺人',event:editingId.value?'编辑演出':'创建演出',session:editingId.value?'编辑场次':'添加场次',tier:editingId.value?'编辑票档':'新增票档'}[kind.value]))
async function load(){loading.value=true;error.value='';try{[agencies.value,artists.value,events.value]=await Promise.all([concertApi.agencies(),concertApi.artists(),concertApi.events()])}catch(e){error.value=e.response?.data?.message || e.message}finally{loading.value=false}}
function open(type,row=null,parent=null){
  kind.value=type; editingId.value=type==='agency'?null:row?.id || null; parentId.value=parent || approvedAgencies.value[0]?.id || null
  if(type==='agency')form.value={name:row?.name || '',licenseNo:row?.license_no || '',contactName:row?.contact_name || '',contactPhone:row?.contact_phone || ''}
  if(type==='artist')form.value={name:row?.name || '',introduction:row?.introduction || ''}
  if(type==='event')form.value={artistId:row?.artist_id || eligibleArtists.value[0]?.id,title:row?.title || '',description:row?.description || '',posterUrl:row?.poster_url || ''}
  if(type==='session')form.value=row?{city:row.city,venue:row.venue,showTime:row.showTime,saleStart:row.saleStart,saleEnd:row.saleEnd,status:row.status}:{city:'',venue:'',showTime:'',saleStart:'',saleEnd:'',status:'OPEN'}
  if(type==='tier')form.value=row?{name:row.name,price:Number(row.price),capacity:Number(row.capacity)}:{name:'',price:280,capacity:100}
  dialog.value=true
}
async function save(){
  if(saving.value)return
  saving.value=true
  try{
    const f=form.value,id=editingId.value,p=parentId.value
    if(kind.value==='agency')await concertApi.apply(f)
    if(kind.value==='artist'){if(!id && !p)throw new Error('请选择已通过审核的公司');await(id?concertApi.updateArtist(id,f):concertApi.createArtist(p,f))}
    if(kind.value==='event')await(id?concertApi.updateEvent(id,f):concertApi.createEvent(f))
    if(kind.value==='session')await(id?concertApi.updateSession(id,f):concertApi.createSession(p,f))
    if(kind.value==='tier')await(id?concertApi.updateTier(id,f):concertApi.createTier(p,f))
    ElMessage.success(kind.value==='agency'?'申请已提交，等待平台审核':'保存成功');dialog.value=false;await load()
  }catch(e){ElMessage.error(e.response?.data?.message || e.message)}finally{saving.value=false}
}
async function action(fn){try{await fn();ElMessage.success('操作成功');await load()}catch(e){if(e!=='cancel' && e!=='close')ElMessage.error(e.response?.data?.message || e.message || '操作失败')}}
function review(a,approved){action(async()=>{const {value}=await ElMessageBox.prompt(approved?'审核备注（可选）':'请填写驳回原因',approved?'通过申请':'驳回申请',{inputType:'textarea',inputValidator:v=>approved || !!v?.trim() || '请填写驳回原因'});await concertApi.review(a.id,{approved,note:value || ''})})}
function grant(a){action(async()=>{const {value}=await ElMessageBox.prompt('输入已注册的团队用户名，该账号将能管理此艺人的演出。','授权团队账号',{inputValidator:v=>!!v?.trim() || '请输入用户名'});await concertApi.grant(a.id,value.trim())})}
function revoke(a,m){action(async()=>{await ElMessageBox.confirm(`撤销 ${m.username} 对 ${a.name} 的演出管理权限？`,'撤销授权',{type:'warning'});await concertApi.revoke(a.id,m.id)})}
function setStatus(e,status){action(async()=>{await ElMessageBox.confirm(status==='PUBLISHED'?'确认发布？发布后观众可查看并购买开放场次。':'确认停售下架？新观众无法下单，已有订单仍可在有效期内支付或退款。',status==='PUBLISHED'?'发布演出':'停售下架');await concertApi.status(e.id,status)})}
onMounted(load)
</script>
<style scoped>
.workspace-head{display:flex;justify-content:space-between;align-items:center;padding:30px 0;gap:20px}.workspace-head small{letter-spacing:3px;color:#ac526f}.workspace-head h1{font-size:28px;margin:12px 0}.workspace-head p{color:#8a8d99}.workspace-tabs{background:#fff;padding:20px 28px;border-radius:16px}.agency-card,.artist-card,.show-card{margin-top:20px;border-radius:12px}.row-head{display:flex;justify-content:space-between;gap:18px;align-items:center;flex-wrap:wrap;margin-bottom:18px}.row-head h2{font-size:20px;margin:8px 0}.row-head p{color:#8a8d99;font-size:13px;margin:8px 0}.actions{margin-top:18px}.next-step{margin-top:18px}.members{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin-top:22px;color:#8a8d99}.session-block{background:#f7f8fb;padding:18px;border-radius:10px;margin-top:16px}.session-block .el-table{border-radius:8px}.event-actions{display:flex;gap:8px;flex-wrap:wrap}.event-actions .el-button{margin:0}.date-pair{display:flex;gap:14px;flex-wrap:wrap}.empty-note{color:#909399;padding:18px 0}
</style>

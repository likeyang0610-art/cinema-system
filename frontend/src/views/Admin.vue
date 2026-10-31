<template>
  <div class="admin-page">
    <el-alert v-if="adminError" :title="adminError" type="error" show-icon :closable="false" class="admin-alert" />
    <div class="admin-city-switch">
      <span>当前城市</span>
      <el-select v-model="currentCity" style="width:120px" @change="changeAdminCity">
        <el-option v-for="city in cities" :key="city" :label="city" :value="city" />
      </el-select>
    </div>
    <el-tabs v-model="tab" @tab-change="onTabChange">
      <!-- 影片管理 -->
      <el-tab-pane label="影片管理" name="movies">
        <div class="toolbar">
          <el-select v-model="movieGenreFilter" clearable filterable placeholder="按影片类型筛选" style="width:190px">
            <el-option v-for="genre in movieGenreOptions" :key="genre" :label="genre" :value="genre" />
          </el-select>
          <el-select v-model="movieTitleFilter" clearable filterable placeholder="按影片名称筛选" style="width:250px">
            <el-option v-for="movie in movies" :key="movie.id" :label="movie.title" :value="movie.id" />
          </el-select>
          <el-button type="primary" @click="openMovie()">新增影片</el-button>
          <el-button @click="loadAll">刷新数据</el-button>
        </div>
        <el-table :data="pagedMovieRows" v-loading="adminLoading" empty-text="暂无影片数据" border stripe>
          <el-table-column prop="id" label="ID" width="60" />
          <el-table-column prop="title" label="片名" width="160" />
          <el-table-column prop="genre" label="影片分类" min-width="150" />
          <el-table-column prop="duration" label="时长" width="80" />
          <el-table-column prop="director" label="导演" width="120" />
          <el-table-column prop="releaseDate" label="上映日期" width="120" />
          <el-table-column prop="offlineDate" label="下架日期" width="120" />
          <el-table-column label="状态" width="90">
            <template #default="{ row }">{{ movieStatusText(row.status) }}</template>
          </el-table-column>
          <el-table-column label="操作" min-width="140" align="center">
            <template #default="{ row }">
              <el-button size="small" @click="openMovie(row)">编辑</el-button>
              <el-button size="small" type="danger" @click="delMovie(row)">{{ row.status === 0 ? '已下架' : '下架' }}</el-button>
            </template>
          </el-table-column>
        </el-table>
        <div class="pager-wrap" v-if="movieFilteredTotal > moviePageSize">
          <el-pagination background layout="prev, pager, next, total" :total="movieFilteredTotal" :page-size="moviePageSize" v-model:current-page="moviePage" @current-change="loadMoviePage" />
        </div>
      </el-tab-pane>

      <el-tab-pane label="影院管理" name="cinemas">
        <div class="toolbar">
          <el-select v-model="cinemaDistrictFilter" clearable filterable placeholder="按区域筛选" style="width:190px">
            <el-option v-for="district in cinemaDistrictOptions" :key="district" :label="district" :value="district" />
          </el-select>
          <el-select v-model="cinemaNameFilter" clearable filterable placeholder="按影院名称筛选" style="width:250px">
            <el-option v-for="cinema in cinemas" :key="cinema.id" :label="cinema.name" :value="cinema.id" />
          </el-select>
          <el-button type="primary" @click="openCinema()">新增影院</el-button>
          <el-button @click="loadAdminCinemas">刷新数据</el-button>
        </div>
        <el-table :data="pagedCinemas" v-loading="cinemaLoading" border stripe empty-text="暂无影院数据">
          <el-table-column prop="city" label="城市" width="90" />
          <el-table-column prop="district" label="行政区" width="110" />
          <el-table-column prop="brand" label="品牌" width="120" />
          <el-table-column prop="name" label="影院名称" min-width="220" />
          <el-table-column prop="address" label="地址" min-width="240" show-overflow-tooltip />
          <el-table-column prop="phone" label="电话" width="140" />
          <el-table-column label="操作" width="140" align="center">
            <template #default="{ row }">
              <el-button size="small" @click="openCinema(row)">编辑</el-button>
              <el-button size="small" type="danger" @click="removeCinema(row)">删除</el-button>
            </template>
          </el-table-column>
        </el-table>
      </el-tab-pane>

      <el-tab-pane label="影厅管理" name="halls">
        <div class="toolbar">
          <el-select v-model="hallManageCinema" clearable filterable placeholder="按影院筛选" style="width:240px">
            <el-option v-for="cinema in cinemas" :key="cinema.id" :label="cinema.name" :value="cinema.id" />
          </el-select>
          <el-button type="primary" @click="openHall()">新增影厅</el-button>
          <el-button @click="loadMoviesHalls">刷新数据</el-button>
        </div>
        <el-table :data="pagedManagedHalls" v-loading="hallLoading" border stripe empty-text="暂无影厅数据">
          <el-table-column label="所属影院" min-width="230"><template #default="{ row }">{{ cinemaName(row.cinemaId) }}</template></el-table-column>
          <el-table-column prop="name" label="影厅名称" width="180" />
          <el-table-column prop="hallType" label="类型" width="120" />
          <el-table-column prop="rowsNo" label="排数" width="80" align="center" />
          <el-table-column prop="colsNo" label="列数" width="80" align="center" />
          <el-table-column prop="capacity" label="座位数" width="90" align="center" />
          <el-table-column label="操作" width="140" align="center">
            <template #default="{ row }">
              <el-button size="small" @click="openHall(row)">编辑</el-button>
              <el-button size="small" type="danger" @click="removeHall(row)">删除</el-button>
            </template>
          </el-table-column>
        </el-table>
      </el-tab-pane>

      <!-- 排片管理 -->
      <el-tab-pane label="排片管理" name="sessions">
        <el-card shadow="never" class="form-card">
          <el-form inline class="session-create-form">
            <el-form-item label="影片">
              <el-select v-model="sessionForm.movieId" filterable placeholder="选择影片" style="width:180px">
                <el-option v-for="m in movies" :key="m.id" :label="m.title" :value="m.id" />
              </el-select>
            </el-form-item>
            <el-form-item label="放映日期">
              <el-date-picker v-model="sessionForm.showDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" :disabled-date="disabledSessionDate" style="width:150px" />
            </el-form-item>
            <el-form-item label="放映时间">
              <el-time-picker v-model="sessionForm.showClock" value-format="HH:mm:ss" format="HH:mm" placeholder="选择时间" style="width:140px" />
            </el-form-item>
            <el-form-item label="影城">
              <el-select v-model="sessionForm.cinemaId" filterable placeholder="选择影城" style="width:220px" @change="sessionForm.hallId = null">
                <el-option v-for="cinema in cinemas" :key="cinema.id" :label="cinema.name" :value="cinema.id" />
              </el-select>
            </el-form-item>
            <el-form-item label="影厅">
              <el-select v-model="sessionForm.hallId" placeholder="选择影厅" :disabled="!sessionForm.cinemaId" style="width:160px">
                <el-option v-for="h in sessionHallOptions" :key="h.id" :label="h.name" :value="h.id" />
              </el-select>
            </el-form-item>
            <el-form-item label="票价">
              <el-input v-model="sessionForm.price" inputmode="decimal" placeholder="输入价格" style="width:110px"><template #prefix>¥</template></el-input>
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="addSession">添加场次</el-button>
              <el-upload :show-file-list="false" accept=".xlsx,.xls" :before-upload="beforeSessionExcel" :http-request="importSessions">
                <el-button type="success" :loading="sessionImporting">一键添加</el-button>
              </el-upload>
              <button type="button" class="import-help" title="一键添加使用说明" @click="showImportHelp">?</button>
            </el-form-item>
            <div v-if="selectedSessionMovie" class="movie-schedule-tip">影片档期：{{ selectedSessionMovie.releaseDate }} 至 {{ selectedSessionMovie.offlineDate }}</div>
          </el-form>
        </el-card>
        <div class="session-filter-bar">
          <div class="session-filter-actions">
            <el-select v-model="sessMovieFilter" filterable default-first-option placeholder="按影片筛选" clearable style="width:190px" @change="onSessionFilterChange">
              <el-option v-for="m in movies" :key="m.id" :label="m.title" :value="m.id" />
            </el-select>
            <el-select v-model="sessCinemaFilter" filterable default-first-option placeholder="按影城筛选" clearable style="width:220px" @change="onSessionCinemaFilterChange">
              <el-option v-for="cinema in cinemas" :key="cinema.id" :label="cinema.name" :value="cinema.id" />
            </el-select>
            <el-select v-model="sessHallFilter" filterable default-first-option placeholder="按影厅筛选" clearable :disabled="!sessCinemaFilter" style="width:170px" @change="onSessionFilterChange">
              <el-option v-for="h in cityHallOptions" :key="h.id" :label="h.name" :value="h.id" />
            </el-select>
            <el-button @click="resetSessFilter">重置筛选</el-button>
          </div>
          <div class="session-result-meta">
            <span>共 <strong>{{ sessionTotal }}</strong> 个场次</span>
            <span>第 {{ sessionPage }} 页</span>
          </div>
        </div>
        <el-table :data="sessions" v-loading="sessionLoading" empty-text="暂无排片数据" border stripe class="session-table">
          <el-table-column prop="id" label="场次 ID" width="90" align="center" />
          <el-table-column prop="movieTitle" label="影片" min-width="210" show-overflow-tooltip />
          <el-table-column prop="cinemaName" label="影城" min-width="220" show-overflow-tooltip />
          <el-table-column prop="hallName" label="影厅" min-width="170" show-overflow-tooltip />
          <el-table-column label="放映时间" width="180">
            <template #default="{ row }">{{ formatShowTime(row.showTime) }}</template>
          </el-table-column>
          <el-table-column label="开场提示" width="120" align="center">
            <template #default="{ row }">
              <el-tag :type="sessionTimingType(row.showTime)" effect="plain">{{ sessionTiming(row.showTime) }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="票价" width="110" align="right">
            <template #default="{ row }"><span class="session-price">¥{{ formatMoney(row.price) }}</span></template>
          </el-table-column>
          <el-table-column label="状态" width="100" align="center">
            <template #default="{ row }">
              <el-tag :type="row.status === 1 ? 'success' : 'info'" effect="light">{{ row.status === 1 ? '可售' : '停售' }}</el-tag>
            </template>
          </el-table-column>
        </el-table>
        <div class="pager-wrap" v-if="sessionTotal > sessionPageSize">
          <el-pagination background layout="prev, pager, next, total" :total="sessionTotal" :page-size="sessionPageSize" v-model:current-page="sessionPage" @current-change="loadSessions" />
        </div>
      </el-tab-pane>

      <!-- 订单管理 -->
      <el-tab-pane label="订单管理" name="orders">
        <el-table :data="orderList" v-loading="orderLoading" border stripe>
          <el-table-column label="订单号" width="180">
            <template #default="{ row }"><button type="button" class="order-no-link" @click="openOrderDetail(row)">{{ row.orderNo }}</button></template>
          </el-table-column>
          <el-table-column prop="username" label="用户" width="100" />
          <el-table-column prop="movieTitle" label="影片" width="150" />
          <el-table-column prop="hallName" label="影厅" width="100" />
          <el-table-column label="场次" width="170">
            <template #default="{ row }">{{ row.showTime }}</template>
          </el-table-column>
          <el-table-column label="座位" min-width="150">
            <template #default="{ row }">
              <el-tag v-for="it in visibleOrderSeats(row)" :key="it.id" size="small" :type="it.status === 1 ? 'info' : ''" :effect="it.status === 1 ? 'plain' : 'light'" style="margin:2px">{{ it.rowNo }}排{{ it.colNo }}座{{ it.status === 1 ? '（已退）' : '' }}</el-tag>
              <button v-if="row.items?.length > 5" type="button" class="seat-more" @click="openOrderDetail(row)">等 {{ row.items.length }} 座</button>
            </template>
          </el-table-column>
          <el-table-column prop="totalPrice" label="金额" width="90" />
          <el-table-column label="状态" width="90">
            <template #default="{ row }">
              <div class="order-status-stack">
                <el-tag :type="orderStatusType(row.status)" size="small">{{ statusText(row.status) }}</el-tag>
                <el-tag v-if="showOrderStarted(row)" type="info" effect="plain" size="small">已开场</el-tag>
              </div>
            </template>
          </el-table-column>
        </el-table>
        <div class="pager-wrap" v-if="orderTotal > orderPageSize">
          <el-pagination background layout="prev, pager, next, total" :total="orderTotal" :page-size="orderPageSize" v-model:current-page="orderPage" @current-change="onOrderPageChange" />
        </div>
      </el-tab-pane>

      <!-- 统计分析 -->
      <el-tab-pane label="统计分析" name="stats" lazy>
        <StatsCharts />
      </el-tab-pane>
    </el-tabs>

    <!-- 影片编辑对话框 -->
    <el-dialog v-model="movieDialog" :title="movieForm.id ? '编辑影片' : '新增影片'" width="560px">
      <el-form :model="movieForm" label-width="108px">
        <el-form-item label="片名"><el-input v-model="movieForm.title" /></el-form-item>
        <el-form-item label="影片分类">
          <el-select v-model="movieForm.genreList" multiple filterable allow-create default-first-option placeholder="请选择动作、恐怖、喜剧等分类" style="width:100%">
            <el-option v-for="genre in genreOptions" :key="genre" :label="genre" :value="genre" />
          </el-select>
        </el-form-item>
        <el-form-item label="语言"><el-select v-model="movieForm.language" style="width:100%"><el-option label="中文" value="中文" /><el-option label="其他" value="其他" /></el-select></el-form-item>
        <el-form-item label="时长"><el-input-number v-model="movieForm.duration" :min="1" /></el-form-item>
        <el-form-item label="导演"><el-input v-model="movieForm.director" /></el-form-item>
        <el-form-item label="主演"><el-input v-model="movieForm.actors" /></el-form-item>
        <el-form-item label="上映日期"><el-date-picker v-model="movieForm.releaseDate" type="date" value-format="YYYY-MM-DD" /></el-form-item>
        <el-form-item label="下架日期"><el-date-picker v-model="movieForm.offlineDate" type="date" value-format="YYYY-MM-DD" /></el-form-item>
        <el-form-item label="影片海报">
          <div class="poster-upload-row">
            <el-upload
              class="poster-uploader"
              accept="image/jpeg,image/png,image/gif,image/webp"
              :show-file-list="false"
              :before-upload="beforePosterUpload"
              :http-request="uploadMoviePoster"
            >
              <div class="poster-upload-box" v-loading="posterUploading">
                <img v-if="movieForm.posterUrl" :src="movieForm.posterUrl" alt="影片海报预览" />
                <div v-else class="poster-placeholder"><b>＋</b><span>选择海报</span></div>
                <div class="poster-mask">{{ movieForm.posterUrl ? '更换海报' : '上传海报' }}</div>
              </div>
            </el-upload>
            <div class="poster-upload-side">
              <p>支持 JPG、PNG、GIF、WebP，最大 5MB</p>
              <el-button v-if="movieForm.posterUrl" size="small" plain type="danger" @click="movieForm.posterUrl = ''">移除海报</el-button>
            </div>
          </div>
        </el-form-item>
        <el-form-item label="简介"><el-input v-model="movieForm.description" type="textarea" :rows="3" /></el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="movieForm.status">
            <el-radio :label="1">上映中</el-radio>
            <el-radio :label="2">即将上映</el-radio>
            <el-radio :label="0">下映</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="movieDialog = false">取消</el-button>
        <el-button type="primary" @click="saveMovie">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="cinemaDialog" :title="cinemaForm.id ? '编辑影院' : '新增影院'" width="520px">
      <el-form :model="cinemaForm" label-width="82px">
        <el-form-item label="城市"><el-input v-model="cinemaForm.city" /></el-form-item>
        <el-form-item label="行政区"><el-input v-model="cinemaForm.district" /></el-form-item>
        <el-form-item label="品牌"><el-input v-model="cinemaForm.brand" /></el-form-item>
        <el-form-item label="影院名称"><el-input v-model="cinemaForm.name" /></el-form-item>
        <el-form-item label="地址"><el-input v-model="cinemaForm.address" /></el-form-item>
        <el-form-item label="电话"><el-input v-model="cinemaForm.phone" /></el-form-item>
      </el-form>
      <template #footer><el-button @click="cinemaDialog = false">取消</el-button><el-button type="primary" @click="saveCinema">保存</el-button></template>
    </el-dialog>

    <el-dialog v-model="hallDialog" :title="hallForm.id ? '编辑影厅' : '新增影厅'" width="500px">
      <el-form :model="hallForm" label-width="82px">
        <el-form-item label="所属影院"><el-select v-model="hallForm.cinemaId" filterable style="width:100%"><el-option v-for="cinema in cinemas" :key="cinema.id" :label="cinema.name" :value="cinema.id" /></el-select></el-form-item>
        <el-form-item label="影厅名称"><el-input v-model="hallForm.name" /></el-form-item>
        <el-form-item label="影厅类型"><el-select v-model="hallForm.hallType" style="width:100%"><el-option v-for="type in ['普通','3D','IMAX','巨幕','杜比影院','4DX']" :key="type" :label="type" :value="type" /></el-select></el-form-item>
        <el-form-item label="排数"><el-input-number v-model="hallForm.rowsNo" :min="1" :max="50" /></el-form-item>
        <el-form-item label="列数"><el-input-number v-model="hallForm.colsNo" :min="1" :max="50" /></el-form-item>
        <el-form-item label="座位数"><span class="capacity-preview">{{ Number(hallForm.rowsNo || 0) * Number(hallForm.colsNo || 0) }}</span></el-form-item>
      </el-form>
      <template #footer><el-button @click="hallDialog = false">取消</el-button><el-button type="primary" @click="saveHall">保存</el-button></template>
    </el-dialog>

    <el-dialog v-model="orderDetailVisible" title="订单详情" width="680px">
      <div v-if="selectedOrder" class="order-detail">
        <el-descriptions :column="2" border>
          <el-descriptions-item label="订单号" :span="2">{{ selectedOrder.orderNo }}</el-descriptions-item>
          <el-descriptions-item label="用户">{{ selectedOrder.username }}</el-descriptions-item>
          <el-descriptions-item label="状态">{{ statusText(selectedOrder.status) }}</el-descriptions-item>
          <el-descriptions-item label="影片">{{ selectedOrder.movieTitle }}</el-descriptions-item>
          <el-descriptions-item label="放映时间">{{ formatShowTime(selectedOrder.showTime) }}</el-descriptions-item>
          <el-descriptions-item label="影城" :span="2">{{ selectedOrder.cinemaName }}（{{ selectedOrder.cinemaAddress }}）</el-descriptions-item>
          <el-descriptions-item label="影厅">{{ selectedOrder.hallName }}</el-descriptions-item>
          <el-descriptions-item label="支付方式">{{ paymentMethodText(selectedOrder.paymentMethod) }}</el-descriptions-item>
          <el-descriptions-item label="下单时间">{{ formatShowTime(selectedOrder.createTime) }}</el-descriptions-item>
          <el-descriptions-item label="付款时间">{{ formatShowTime(selectedOrder.payTime) }}</el-descriptions-item>
          <el-descriptions-item label="原价">¥{{ formatMoney(selectedOrder.originalPrice) }}</el-descriptions-item>
          <el-descriptions-item label="优惠">¥{{ formatMoney(selectedOrder.discountAmount) }}</el-descriptions-item>
          <el-descriptions-item label="实付" :span="2"><b class="detail-total">¥{{ formatMoney(selectedOrder.totalPrice) }}</b></el-descriptions-item>
        </el-descriptions>
        <h3>全部座位（{{ selectedOrder.items?.length || 0 }}张）</h3>
        <div class="detail-seats"><el-tag v-for="seat in selectedOrder.items || []" :key="seat.id" :type="seat.status === 1 ? 'info' : ''" :effect="seat.status === 1 ? 'plain' : 'light'">{{ seat.rowNo }}排{{ seat.colNo }}座{{ seat.status === 1 ? '（已退）' : '' }}</el-tag></div>
      </div>
    </el-dialog>
  </div>
  <div v-if="tab === 'cinemas' && cinemaTotal > cinemaPageSize" class="pager-wrap"><el-pagination background layout="prev, pager, next, total" :total="cinemaTotal" :page-size="cinemaPageSize" v-model:current-page="cinemaPage" @current-change="onCinemaPageChange" /></div>
  <div v-if="tab === 'halls' && hallTotal > hallPageSize" class="pager-wrap"><el-pagination background layout="prev, pager, next, total" :total="hallTotal" :page-size="hallPageSize" v-model:current-page="hallPage" @current-change="onHallPageChange" /></div>
</template>

<script setup>
import { computed, ref, onMounted, watch } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { adminApi, cinemaApi } from '../api'
import { useUserStore } from '../stores/user'
import StatsCharts from '../components/StatsCharts.vue'

const router = useRouter()
const userStore = useUserStore()
const tab = ref('movies')
const movies = ref([])
const movieRows = ref([])
const movieTotal = ref(0)
const moviePage = ref(1)
const moviePageSize = ref(30)
const movieGenreFilter = ref(null)
const movieTitleFilter = ref(null)
const movieGenreOptions = computed(() => {
  const values = new Set()
  movies.value.forEach(movie => String(movie.genre || '').split(/[\\/、,，]+/).map(value => value.trim()).filter(Boolean).forEach(value => values.add(value)))
  return [...values].sort((a, b) => a.localeCompare(b, 'zh-CN'))
})
const filteredMovieRows = computed(() => {
  const genre = movieGenreFilter.value
  const titleId = movieTitleFilter.value == null ? null : Number(movieTitleFilter.value)
  return movieRows.value.filter(movie => {
    const genreMatched = !genre || String(movie.genre || '').split(/[\\/、,，]+/).map(value => value.trim()).includes(genre)
    const titleMatched = titleId == null || Number(movie.id) === titleId
    return genreMatched && titleMatched
  })
})
const movieFilteredTotal = computed(() => filteredMovieRows.value.length)
const pagedMovieRows = computed(() => filteredMovieRows.value.slice((moviePage.value - 1) * moviePageSize.value, moviePage.value * moviePageSize.value))
const halls = ref([])
const cities = ref(['济南'])
const currentCity = ref('济南')
const cinemas = ref([])
const cinemaPage = ref(1)
const cinemaPageSize = 10
const cinemaDistrictFilter = ref(null)
const cinemaNameFilter = ref(null)
const cinemaDistrictOptions = computed(() => [...new Set(cinemas.value.map(item => item.district).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'zh-CN')))
const filteredCinemas = computed(() => cinemas.value.filter(item =>
  (!cinemaDistrictFilter.value || item.district === cinemaDistrictFilter.value)
  && (cinemaNameFilter.value == null || Number(item.id) === Number(cinemaNameFilter.value))))
const cinemaTotal = computed(() => filteredCinemas.value.length)
const pagedCinemas = computed(() => filteredCinemas.value.slice((cinemaPage.value - 1) * cinemaPageSize, cinemaPage.value * cinemaPageSize))
const cinemaLoading = ref(false)
const hallLoading = ref(false)
const cinemaDialog = ref(false)
const hallDialog = ref(false)
const cinemaForm = ref({})
const hallForm = ref({})
const hallManageCinema = ref(null)
const hallPage = ref(1)
const hallPageSize = 10
const hallTotal = computed(() => managedHalls.value.length)
const pagedManagedHalls = computed(() => managedHalls.value.slice((hallPage.value - 1) * hallPageSize, hallPage.value * hallPageSize))
watch([cinemaDistrictFilter, cinemaNameFilter], () => { cinemaPage.value = 1 })
watch(hallManageCinema, () => { hallPage.value = 1 })
watch([movieGenreFilter, movieTitleFilter], () => { moviePage.value = 1 })
const adminLoading = ref(false)
const adminError = ref('')
const sessions = ref([])
const sessionsLoaded = ref(false)
const sessionLoading = ref(false)
const sessionTotal = ref(0)
const sessionPage = ref(1)
const sessionPageSize = ref(30)
const orderList = ref([])
const orderTotal = ref(0)
const orderPage = ref(1)
const orderPageSize = ref(20)
const ordersLoaded = ref(false)
const orderLoading = ref(false)
const movieDialog = ref(false)
const movieForm = ref({})
const posterUploading = ref(false)
const sessionImporting = ref(false)
const orderDetailVisible = ref(false)
const selectedOrder = ref(null)
const genreOptions = ['动作', '恐怖', '喜剧', '爱情', '科幻', '动画', '剧情', '悬疑', '犯罪', '冒险', '战争', '历史', '家庭', '纪录片']
const managedHalls = computed(() => hallManageCinema.value
  ? halls.value.filter(item => Number(item.cinemaId) === Number(hallManageCinema.value))
  : halls.value)
const cinemaName = id => cinemas.value.find(item => Number(item.id) === Number(id))?.name || `影院 #${id}`

const statusMap = { 0: '待支付', 1: '已支付', 2: '已取消', 3: '已退票', 4: '未支付' }
const statusText = s => statusMap[s] || '未知'
const orderStatusType = s => ({ 0: 'warning', 1: 'success', 2: 'info', 3: 'danger', 4: 'info' }[s] || 'info')
const movieStatusText = s => ({ 0: '已下映', 1: '上映中', 2: '即将上映' }[s] || '未知')
const formatShowTime = value => String(value || '--').replace('T', ' ').slice(0, 16)
const formatMoney = value => (Number(value) || 0).toFixed(2)

function parseShowTime(value) {
  const date = new Date(String(value || '').replace(' ', 'T'))
  return Number.isNaN(date.getTime()) ? null : date
}

function sessionTiming(value) {
  const date = parseShowTime(value)
  if (!date) return '--'
  const now = new Date()
  if (date.getTime() < now.getTime()) return '已开场'
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate())
  const target = new Date(date.getFullYear(), date.getMonth(), date.getDate())
  const days = Math.round((target - today) / 86400000)
  const time = String(date.getHours()).padStart(2, '0') + ':' + String(date.getMinutes()).padStart(2, '0')
  if (days === 0) return '今天 ' + time
  if (days === 1) return '明天 ' + time
  return days + ' 天后'
}

function sessionTimingType(value) {
  const date = parseShowTime(value)
  if (!date || date.getTime() < Date.now()) return 'info'
  const hours = (date.getTime() - Date.now()) / 3600000
  return hours <= 24 ? 'danger' : hours <= 72 ? 'warning' : 'primary'
}

function showOrderStarted(row) {
  return [0, 1, 4].includes(Number(row?.status)) && sessionTiming(row?.showTime) === '已开场'
}

const sessionForm = ref({ movieId: null, cinemaId: null, hallId: null, showDate: '', showClock: '', price: '35.00' })
const selectedSessionMovie = computed(() => movies.value.find(item => Number(item.id) === Number(sessionForm.value.movieId)))
const sessionHallOptions = computed(() => sessionForm.value.cinemaId
  ? halls.value.filter(item => Number(item.cinemaId) === Number(sessionForm.value.cinemaId))
  : [])
const cityHallOptions = computed(() => {
  if (!sessCinemaFilter.value) return []
  return halls.value.filter(item => Number(item.cinemaId) === Number(sessCinemaFilter.value))
})
const sessMovieFilter = ref(null)
const sessCinemaFilter = ref(null)
const sessHallFilter = ref(null)
function resetSessFilter() {
  sessMovieFilter.value = null
  sessCinemaFilter.value = null
  sessHallFilter.value = null
  loadSessions(1)
}
function onSessionFilterChange() { loadSessions(1) }
function onSessionCinemaFilterChange() {
  sessHallFilter.value = null
  loadSessions(1)
}

function apiError(e) {
  if (e.response?.status === 401) {
    userStore.logout()
    ElMessage.error('管理员登录已失效，请重新登录')
    router.replace({ path: '/login', query: { role: 'admin', redirect: '/admin' } })
    return
  }
  const message = '管理数据加载失败: ' + (e.response?.data?.message || (e.response?.status ? ('HTTP ' + e.response.status) : e.message))
  adminError.value = message
  ElMessage.error(message)
}

async function loadMoviesHalls() {
  adminLoading.value = true
  adminError.value = ''
  try {
    const [options, h, cityResult] = await Promise.all([adminApi.movieOptions(), adminApi.halls(), cinemaApi.cities()])
    const movieOptions = options.data.data || []
    // 影片管理使用完整影片选项做本地筛选，再按 30 条分页，保证筛选不会只作用于当前页。
    movieRows.value = movieOptions
    movieTotal.value = movieOptions.length
    movies.value = movieOptions
    halls.value = h.data.data || []
    hallPage.value = 1
    cities.value = cityResult.data.data?.length ? cityResult.data.data : ['济南']
    if (!cities.value.includes(currentCity.value)) currentCity.value = cities.value[0]
    await loadAdminCinemas()
  } catch (e) {
    movieRows.value = []
    movieTotal.value = 0
    movies.value = []
    halls.value = []
    apiError(e)
  } finally {
    adminLoading.value = false
  }
}

async function loadAdminCinemas() {
  cinemaLoading.value = true
  try {
    const result = await adminApi.cinemas(currentCity.value)
    cinemas.value = result.data.data || []
    cinemaPage.value = 1
  } catch (e) { apiError(e) } finally { cinemaLoading.value = false }
}

function onCinemaPageChange(page) { cinemaPage.value = page }
function onHallPageChange(page) { hallPage.value = page }

function openCinema(row) {
  cinemaForm.value = row ? { ...row } : { city: currentCity.value, brand: '', district: '', name: '', address: '', phone: '' }
  cinemaDialog.value = true
}

async function saveCinema() {
  if (!String(cinemaForm.value.city || '').trim() || !String(cinemaForm.value.name || '').trim()) return ElMessage.warning('请填写城市和影院名称')
  const request = cinemaForm.value.id
    ? adminApi.updateCinema(cinemaForm.value.id, { ...cinemaForm.value })
    : adminApi.createCinema({ ...cinemaForm.value })
  try {
    const { data } = await request
    if (data.code !== 200) return ElMessage.error(data.message)
    cinemaDialog.value = false
    ElMessage.success(cinemaForm.value.id ? '影院修改成功' : '影院创建成功')
    await loadAdminCinemas()
    await loadMoviesHalls()
  } catch (e) { apiError(e) }
}

async function removeCinema(row) {
  try {
    await ElMessageBox.confirm(`确定删除影院「${row.name}」？仅允许删除没有影厅的影院。`, '删除影院', { type: 'warning' })
    const { data } = await adminApi.deleteCinema(row.id)
    if (data.code !== 200) return ElMessage.error(data.message)
    ElMessage.success('影院已删除')
    await loadAdminCinemas()
  } catch (e) { if (e !== 'cancel' && e !== 'close') apiError(e) }
}

function openHall(row) {
  hallForm.value = row ? { ...row } : { cinemaId: hallManageCinema.value || null, name: '', hallType: '普通', rowsNo: 10, colsNo: 10 }
  hallDialog.value = true
}

async function saveHall() {
  if (!hallForm.value.cinemaId || !String(hallForm.value.name || '').trim()) return ElMessage.warning('请选择影院并填写影厅名称')
  const payload = { ...hallForm.value, rowsNo: Number(hallForm.value.rowsNo), colsNo: Number(hallForm.value.colsNo) }
  const request = hallForm.value.id ? adminApi.updateHall(hallForm.value.id, payload) : adminApi.createHall(payload)
  try {
    const { data } = await request
    if (data.code !== 200) return ElMessage.error(data.message)
    hallDialog.value = false
    ElMessage.success(hallForm.value.id ? '影厅修改成功' : '影厅创建成功')
    await loadMoviesHalls()
  } catch (e) { apiError(e) }
}

async function removeHall(row) {
  try {
    await ElMessageBox.confirm(`确定删除影厅「${row.name}」？已有排片的影厅不能删除。`, '删除影厅', { type: 'warning' })
    const { data } = await adminApi.deleteHall(row.id)
    if (data.code !== 200) return ElMessage.error(data.message)
    ElMessage.success('影厅已删除')
    await loadMoviesHalls()
  } catch (e) { if (e !== 'cancel' && e !== 'close') apiError(e) }
}

async function changeAdminCity() {
  sessionForm.value.cinemaId = null
  sessionForm.value.hallId = null
  cinemaDistrictFilter.value = null
  cinemaNameFilter.value = null
  hallManageCinema.value = null
  movieGenreFilter.value = null
  movieTitleFilter.value = null
  sessCinemaFilter.value = null
  sessHallFilter.value = null
  await loadAdminCinemas()
  if (sessionsLoaded.value) await loadSessions(1)
}

async function loadMoviePage(page = 1) {
  moviePage.value = page
}

async function loadSessions(page = 1) {
  sessionPage.value = page
  sessionLoading.value = true
  try {
    const s = await adminApi.sessions(page, sessionPageSize.value, sessMovieFilter.value, sessHallFilter.value, currentCity.value, sessCinemaFilter.value)
    sessions.value = s.data.data?.list || []
    sessionTotal.value = s.data.data?.total || 0
    sessionsLoaded.value = true
  } catch (e) {
    sessions.value = []
    sessionTotal.value = 0
    apiError(e)
  } finally {
    sessionLoading.value = false
  }
}

async function loadOrders(page = 1) {
  orderPage.value = page
  orderLoading.value = true
  try {
    const o = await adminApi.orders(page, orderPageSize.value)
    orderList.value = o.data.data.list || []
    orderTotal.value = o.data.data.total || 0
    ordersLoaded.value = true
  } catch (e) { apiError(e) }
  orderLoading.value = false
}

async function onTabChange(name) {
  if (name === 'sessions' && !sessionsLoaded.value) loadSessions(1)
  if (name === 'orders' && !ordersLoaded.value) loadOrders(1)
}

function onOrderPageChange(page) { loadOrders(page) }

async function loadAll() {
  await loadMoviesHalls()
  if (sessionsLoaded.value) loadSessions(sessionPage.value)
  if (ordersLoaded.value) loadOrders(orderPage.value)
}

function openMovie(row) {
  movieForm.value = row
    ? { ...row, genreList: String(row.genre || '').split('/').map(x => x.trim()).filter(Boolean) }
    : { status: 1, language: '中文', genreList: [], releaseDate: '', offlineDate: '' }
  movieDialog.value = true
}

function beforePosterUpload(file) {
  const allowed = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'].includes(file.type)
  if (!allowed) {
    ElMessage.error('请选择 JPG、PNG、GIF 或 WebP 图片')
    return false
  }
  if (file.size > 5 * 1024 * 1024) {
    ElMessage.error('影片海报不能超过 5MB')
    return false
  }
  return true
}

async function uploadMoviePoster(options) {
  posterUploading.value = true
  try {
    const { data } = await adminApi.uploadMoviePoster(options.file)
    if (data.code !== 200) throw new Error(data.message)
    movieForm.value.posterUrl = data.data.url
    options.onSuccess?.(data)
    ElMessage.success('海报上传成功')
  } catch (error) {
    options.onError?.(error)
    ElMessage.error(error.response?.data?.message || error.message || '海报上传失败')
  } finally {
    posterUploading.value = false
  }
}

async function saveMovie() {
  if (!String(movieForm.value.title || '').trim()) return ElMessage.warning('请填写片名')
  if (!movieForm.value.genreList?.length) return ElMessage.warning('请至少选择一个影片分类')
  if (!movieForm.value.releaseDate) return ElMessage.warning('请选择上映日期')
  if (!movieForm.value.offlineDate) return ElMessage.warning('请选择下架日期')
  if (movieForm.value.offlineDate < movieForm.value.releaseDate) return ElMessage.warning('下架日期不能早于上映日期')
  const showingDays = Math.round((new Date(movieForm.value.offlineDate + 'T00:00:00') - new Date(movieForm.value.releaseDate + 'T00:00:00')) / 86400000) + 1
  if (showingDays < 25 || showingDays > 40) return ElMessage.warning('影片上映周期必须为 25–40 天')
  const payload = { ...movieForm.value, genre: movieForm.value.genreList.join('/') }
  delete payload.genreList
  // 影片价格由具体排片决定，影片管理不再写入基础票价。
  delete payload.basePrice
  const { data } = await adminApi.saveMovie(payload)
  data.code === 200 ? (ElMessage.success('保存成功'), (movieDialog.value = false), loadAll()) : ElMessage.error(data.message)
}

async function delMovie(row) {
  if (row.status === 0) return ElMessage.info('该影片已经下架')
  await ElMessageBox.confirm(`影片「${row.title}」已有历史数据时将下架并保留订单、评价和排片；无关联数据时才会物理删除。确定继续？`, '下架影片', { type: 'warning' })
  const { data } = await adminApi.deleteMovie(row.id)
  data.code === 200 ? (ElMessage.success('影片已下架并保留历史数据'), loadAll()) : ElMessage.error(data.message)
}

async function addSession() {
  if (!sessionForm.value.movieId || !sessionForm.value.showDate || !sessionForm.value.showClock || !sessionForm.value.cinemaId || !sessionForm.value.hallId) {
    return ElMessage.warning('请完整填写排片信息')
  }
  const movie = selectedSessionMovie.value
  const showDate = sessionForm.value.showDate
  if (!movie?.releaseDate || !movie?.offlineDate) return ElMessage.warning('该影片档期不完整，请先编辑影片')
  if (showDate < movie.releaseDate || showDate > movie.offlineDate) {
    return ElMessage.warning(`排片日期必须在 ${movie.releaseDate} 至 ${movie.offlineDate} 之间`)
  }
  const price = Number(sessionForm.value.price)
  if (!Number.isFinite(price) || price <= 0) return ElMessage.warning('请输入正确的票价')
  const { data } = await adminApi.createSession({
    movieId: sessionForm.value.movieId,
    hallId: sessionForm.value.hallId,
    showTime: `${sessionForm.value.showDate} ${sessionForm.value.showClock}`,
    price,
    status: 1
  })
  data.code === 200 ? (ElMessage.success('排片成功'), loadSessions(1)) : ElMessage.error(data.message)
}

function disabledSessionDate(date) {
  const movie = selectedSessionMovie.value
  if (!movie?.releaseDate || !movie?.offlineDate) return false
  const value = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
  return value < movie.releaseDate || value > movie.offlineDate
}

function beforeSessionExcel(file) {
  if (!/\.(xlsx|xls)$/i.test(file.name || '')) {
    ElMessage.error('一键添加仅支持 Excel 文件')
    return false
  }
  if (file.size > 5 * 1024 * 1024) {
    ElMessage.error('Excel 文件不能超过 5MB')
    return false
  }
  return true
}

async function importSessions(options) {
  sessionImporting.value = true
  try {
    const result = await adminApi.importSessions(options.file, currentCity.value)
    if (result.data.code !== 200) throw new Error(result.data.message)
    options.onSuccess?.(result.data)
    ElMessage.success(result.data.data?.message || '排片导入成功')
    await loadSessions(1)
  } catch (error) {
    options.onError?.(error)
    ElMessage.error(error.response?.data?.message || error.message || '排片导入失败')
  } finally { sessionImporting.value = false }
}

function showImportHelp() {
  ElMessageBox.alert('仅支持 Excel（.xlsx/.xls）。第一行列顺序必须为：影片、放映日期、放映时间、影城、影厅、价格；名称需与系统一致。', '一键添加使用说明', {
    confirmButtonText: '知道了'
  })
}

function visibleOrderSeats(row) { return (row.items || []).slice(0, 5) }
function openOrderDetail(row) { selectedOrder.value = row; orderDetailVisible.value = true }
function paymentMethodText(method) {
  return ({ WALLET: '钱包支付', WECHAT: '微信支付', ALIPAY: '支付宝' }[method] || method || '未支付')
}

onMounted(loadMoviesHalls)
</script>

<style scoped>
.admin-page { position: relative; }
.admin-city-switch { position: absolute; z-index: 3; top: 0; right: 0; display: flex; height: 40px; align-items: center; gap: 10px; color: #606266; font-size: 14px; }
.toolbar { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; margin-bottom: 12px; }
.form-card { margin-bottom: 12px; }
.session-create-form { position: relative; display: flex; align-items: flex-start; gap: 0 4px; flex-wrap: wrap; padding-bottom: 28px; }
.session-create-form :deep(.el-form-item) { margin-right: 12px; }
.session-create-form :deep(.el-upload) { display: inline-flex; margin-left: 8px; }
.movie-schedule-tip { position: absolute; bottom: 0; left: 0; color: #909399; font-size: 12px; }
.import-help { display: inline-grid; width: 24px; height: 24px; margin-left: 8px; border: 1px solid #b9c3d0; border-radius: 50%; background: #fff; place-items: center; color: #7b8794; font-weight: 700; cursor: pointer; }
.import-help:hover { border-color: #409eff; color: #409eff; }
.admin-alert { margin-bottom: 14px; }
.pager-wrap { margin-top: 14px; display: flex; justify-content: flex-end; }
.session-filter-bar {
  display: flex; align-items: center; justify-content: space-between;
  min-height: 48px; margin-top: 12px; padding: 8px 12px;
  border: 1px solid #ebeef5; border-radius: 4px; background: #fff;
}
.session-filter-actions { display: flex; align-items: center; gap: 10px; }
.session-result-meta { display: flex; align-items: center; gap: 18px; color: #909399; font-size: 13px; }
.session-result-meta strong { color: #409eff; font-size: 15px; }
.session-table { margin-top: 12px; width: 100%; }
.session-price { color: #f56c6c; font-weight: 600; font-variant-numeric: tabular-nums; }
.order-status-stack { display: flex; flex-direction: column; align-items: center; gap: 5px; }
.order-no-link { padding: 0; border: 0; background: transparent; color: #409eff; font: inherit; cursor: pointer; text-align: left; }
.order-no-link:hover { color: #f03d3d; text-decoration: underline; }
.seat-more { margin: 2px; padding: 2px 6px; border: 0; background: transparent; color: #409eff; cursor: pointer; }
.order-detail h3 { margin: 20px 0 12px; font-size: 15px; }
.detail-seats { display: flex; max-height: 180px; overflow-y: auto; gap: 8px; flex-wrap: wrap; }
.detail-total { color: #f56c6c; font-size: 18px; }
.form-tip { margin-left: 10px; color: #909399; font-size: 12px; }
.poster-upload-row { display: flex; align-items: center; gap: 18px; }
.poster-uploader { display: block; }
.poster-upload-box { position: relative; width: 120px; height: 168px; overflow: hidden; border: 1px dashed #c0c4cc; border-radius: 8px; background: #f7f8fa; cursor: pointer; }
.poster-upload-box:hover { border-color: #409eff; }
.poster-upload-box img { width: 100%; height: 100%; object-fit: cover; display: block; }
.poster-placeholder { width: 100%; height: 100%; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 6px; color: #909399; }
.poster-placeholder b { color: #a8abb2; font-size: 32px; font-weight: 300; line-height: 1; }
.poster-placeholder span { font-size: 13px; }
.poster-mask { position: absolute; right: 0; bottom: 0; left: 0; padding: 6px 0; background: rgba(0,0,0,.58); color: #fff; font-size: 12px; text-align: center; opacity: 0; transition: opacity .2s; }
.poster-upload-box:hover .poster-mask { opacity: 1; }
.poster-upload-side { display: flex; align-items: flex-start; flex-direction: column; gap: 12px; }
.poster-upload-side p { margin: 0; color: #909399; font-size: 12px; }

@media (max-width: 900px) {
  .admin-city-switch { position: static; justify-content: flex-end; margin-bottom: 8px; }
  .session-filter-bar { align-items: flex-start; flex-direction: column; gap: 10px; }
  .session-filter-actions { width: 100%; flex-wrap: wrap; }
}
</style>

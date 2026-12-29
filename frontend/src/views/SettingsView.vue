<script setup>
import { nextTick, onBeforeUnmount, onMounted, ref } from 'vue';
import UiIcon from '../components/UiIcon.vue';
import ActionButton from '../components/ActionButton.vue';
import ModuleUpdatePanel from '../components/ModuleUpdatePanel.vue';
import { PREVIEW_MIN, PREVIEW_MAX } from '../composables/useUiPreferences.js';
import { SYNC_MAX, SYNC_INTERVAL_MAX, SYNC_RETRIES_MAX } from '../composables/useSyncSettings.js';
defineProps({ preferences: Object, syncSettings: Object, updates: Object, moduleInfo: Object });
const active = ref(''), root = ref(null), heading = ref(null);
const scrolled = ref(false);
let scrollPane;
const trackScroll = () => { scrolled.value = (scrollPane?.scrollTop || 0) > 8; };
onMounted(() => {
  scrollPane = root.value.closest('.page');
  scrollPane.addEventListener('scroll', trackScroll, { passive: true });
});
onBeforeUnmount(() => scrollPane?.removeEventListener('scroll', trackScroll));
const entries = [
  { id: 'sync', title: '规则同步', icon: 'sync' },
  { id: 'preview', title: '内容预览', icon: 'rules' },
  { id: 'updates', title: '模块更新', icon: 'download' },
];
const positions = new Map();
let lastEntry = '', revision = 0;
async function show(id) {
  if (id && !entries.some(entry => entry.id === id)) return;
  const pane = root.value?.closest('.page');
  if (!pane || active.value === id) return;
  positions.set(active.value, pane.scrollTop);
  if (id) lastEntry = id;
  active.value = id;
  const current = ++revision;
  await nextTick();
  if (current !== revision || !root.value) return;
  pane.scrollTop = positions.get(id) || 0;
  trackScroll();
  const focus = id ? heading.value : root.value.querySelector(`[data-settings-entry="${lastEntry}"]`);
  focus?.focus({ preventScroll: true });
}
</script>

<template>
  <div ref="root" class="view-content" @keydown.esc="active && show('')">
    <div class="page-heading settings-heading" :class="{ 'settings-detail-heading': !!active, 'is-scrolled': !!active && scrolled }">
      <button v-if="active" id="settingsBack" type="button" class="settings-back" aria-label="返回设置" @click="show('')"><UiIcon name="back" /><span>设置</span></button>
      <span v-if="active" class="settings-separator" aria-hidden="true">/</span>
      <h1 ref="heading" tabindex="-1">{{ entries.find(entry => entry.id === active)?.title || '设置' }}</h1>
    </div>
    <div v-show="!active" id="settingsMenu" class="card settings-menu" role="group" aria-label="设置项目">
      <template v-for="entry in entries" :key="entry.id">
        <button type="button" class="settings-entry" :data-settings-entry="entry.id" :aria-controls="'settings-' + entry.id" @click="show(entry.id)">
          <span class="settings-entry-icon"><UiIcon :name="entry.icon" /></span>
          <span class="settings-entry-label">{{ entry.title }}</span>
          <span class="settings-entry-value">{{ entry.id === 'sync' ? (syncSettings.ready ? syncSettings.count + ' 并发 · ' + syncSettings.interval + ' 分钟' : '未读取') : entry.id === 'updates' ? '当前 v' + moduleInfo.version : preferences.characters + ' 字符' }}</span>
          <UiIcon name="chevron" />
        </button>
      </template>
    </div>
    <div v-show="!!active" class="settings-detail">
      <section v-show="active === 'sync'" id="settings-sync" class="card preview-settings" aria-labelledby="syncSettingsTitle">
        <h2 id="syncSettingsTitle">规则同步</h2>
        <form novalidate @submit.prevent="syncSettings.save">
          <label for="syncConcurrency">同步并发数量</label>
          <p id="syncConcurrencyHelp" class="subtle">默认 10，可设置 1–{{ SYNC_MAX }}。多个来源同时下载，全部校验通过后一次性更新规则。网络较慢或设备资源紧张时可调低。</p>
          <input id="syncConcurrency" v-model="syncSettings.draft" class="search" type="number" inputmode="numeric" min="1" :max="SYNC_MAX" step="1" :disabled="!syncSettings.ready || syncSettings.busy" aria-describedby="syncConcurrencyHelp syncSettingsStatus">
          <div class="setting-field"><label for="syncInterval">同步时间间隔（分钟）</label><p id="syncIntervalHelp" class="subtle">默认 30。再次手动同步时，间隔内复用成功来源的缓存，失败来源继续重试；0 表示每次重新下载。</p><input id="syncInterval" v-model="syncSettings.intervalDraft" class="search" type="number" inputmode="numeric" min="0" :max="SYNC_INTERVAL_MAX" step="1" :disabled="!syncSettings.ready || syncSettings.busy" aria-describedby="syncIntervalHelp syncSettingsStatus"></div>
          <div class="setting-field"><label for="syncRetries">失败重试次数</label><p id="syncRetriesHelp" class="subtle">默认 2，即首次失败后最多再试 2 次。切换下载通道也计入该来源的重试次数；0 表示不重试。</p><input id="syncRetries" v-model="syncSettings.retriesDraft" class="search" type="number" inputmode="numeric" min="0" :max="SYNC_RETRIES_MAX" step="1" :disabled="!syncSettings.ready || syncSettings.busy" aria-describedby="syncRetriesHelp syncSettingsStatus"></div>
          <div class="setting-field"><ActionButton id="saveSyncSettings" variant="primary" :busy="syncSettings.busy" :disabled="!syncSettings.ready" @click="syncSettings.save">{{ syncSettings.busy ? '保存中…' : '保存设置' }}</ActionButton></div>
          <p id="syncSettingsStatus" class="sync-note" :data-kind="syncSettings.error ? 'error' : 'success'" role="status">{{ syncSettings.error || syncSettings.message }}</p>
          <button v-if="!syncSettings.ready" type="button" class="btn" :disabled="syncSettings.busy" @click="syncSettings.load">重新读取</button>
        </form>
      </section>
      <section v-show="active === 'preview'" id="settings-preview" class="card preview-settings" aria-labelledby="previewSettingsTitle">
        <h2 id="previewSettingsTitle">内容预览</h2>
        <form novalidate @submit.prevent="preferences.save">
          <label for="previewCharacters">每个来源的预览字符数</label>
          <p id="previewCharactersHelp" class="subtle">默认 500，可设置 {{ PREVIEW_MIN }}–{{ PREVIEW_MAX }} 个字符。仅影响只读预览，不影响规则同步。</p>
          <div class="row"><input id="previewCharacters" v-model="preferences.draft" class="search" type="number" inputmode="numeric" :min="PREVIEW_MIN" :max="PREVIEW_MAX" step="1" :aria-invalid="!!preferences.error" aria-describedby="previewCharactersHelp previewSettingsStatus"><button id="savePreviewSettings" type="submit" class="btn primary">保存设置</button></div>
          <p id="previewSettingsStatus" class="sync-note" :data-kind="preferences.error ? 'error' : 'success'" role="status">{{ preferences.error || preferences.message }}</p>
        </form>
      </section>
      <div v-show="active === 'updates'" id="settings-updates-pane">
        <ModuleUpdatePanel :updates="updates" :module-info="moduleInfo" :active="active === 'updates'" />
      </div>
    </div>
  </div>
</template>

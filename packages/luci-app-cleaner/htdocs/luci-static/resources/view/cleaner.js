'use strict';
'require view';
'require rpc';
'require ui';

var callScan = rpc.declare({
	object: 'luci.cleaner',
	method: 'scan',
	expect: { '': {} }
});

var callClean = rpc.declare({
	object: 'luci.cleaner',
	method: 'clean',
	params: ['categories'],
	expect: { '': {} }
});

function fmt(n) {
	n = +n || 0;
	if (n < 1024) return n + ' B';
	if (n < 1048576) return (n / 1024).toFixed(1) + ' KB';
	if (n < 1073741824) return (n / 1048576).toFixed(1) + ' MB';
	return (n / 1073741824).toFixed(2) + ' GB';
}

function bar(used, total) {
	var pct = total > 0 ? Math.min(100, Math.round(used * 100 / total)) : 0;
	var color = pct >= 90 ? '#ef4444' : pct >= 75 ? '#f59e0b' : '#0ea5e9';
	return E('div', { style: 'height:10px;border-radius:5px;background:rgba(127,127,127,.25);overflow:hidden' }, [
		E('div', { style: 'height:100%;width:' + pct + '%;background:' + color + ';border-radius:5px;transition:width .4s' })
	]);
}

function statCard(title, main, sub, used, total) {
	return E('div', { style: 'flex:1 1 200px;padding:14px;border:1px solid rgba(127,127,127,.35);border-radius:12px' }, [
		E('div', { style: 'opacity:.75;font-size:.9em' }, title),
		E('div', { style: 'font-size:1.5em;font-weight:700;margin:4px 0' }, main),
		E('div', { style: 'opacity:.75;font-size:.9em;margin-bottom:8px' }, sub),
		bar(used, total)
	]);
}

return view.extend({
	load: function() {
		return callScan();
	},

	render: function(data) {
		var self = this;
		var checks = {};

		var cards = E('div', { style: 'display:flex;gap:12px;flex-wrap:wrap;margin-bottom:16px' }, [
			statCard('存储空间 /overlay',
				fmt(data.overlay_avail) + ' 可用',
				'已用 ' + fmt(data.overlay_used) + ' / 共 ' + fmt(data.overlay_total),
				data.overlay_used, data.overlay_total),
			statCard('内存',
				fmt(data.mem_avail) + ' 可用',
				'文件缓存 ' + fmt(data.mem_cached) + ' / 共 ' + fmt(data.mem_total),
				data.mem_total - data.mem_avail, data.mem_total),
			statCard('临时空间 /tmp',
				fmt(data.tmp_used) + ' 已用',
				'内存盘，重启自动清空',
				data.tmp_used, Math.max(data.tmp_used, 1))
		]);

		var rows = (data.categories || []).map(function(c) {
			var cb = E('input', { type: 'checkbox' });
			cb.checked = !!c.safe && c.size > 0;
			cb.disabled = c.size <= 0;
			checks[c.id] = cb;
			return E('label', {
				style: 'display:flex;align-items:center;gap:12px;padding:12px 14px;' +
					'border:1px solid rgba(127,127,127,.35);border-radius:12px;cursor:pointer;' +
					(c.size > 0 ? '' : 'opacity:.55;')
			}, [
				cb,
				E('span', { style: 'flex:1' }, [
					E('span', { style: 'font-weight:600' }, c.label),
					E('br'),
					E('span', { style: 'opacity:.75;font-size:.9em' }, c.desc)
				]),
				E('span', { style: 'font-weight:700;font-variant-numeric:tabular-nums' }, fmt(c.size))
			]);
		});

		var status = E('div', { style: 'margin:12px 0;min-height:1.4em' });

		var cleanBtn = E('button', {
			class: 'btn cbi-button-action important',
			click: function() {
				var cats = Object.keys(checks).filter(function(id) {
					return checks[id].checked && !checks[id].disabled;
				});
				if (!cats.length) {
					status.textContent = '先勾选要清理的项目。';
					return;
				}
				cleanBtn.disabled = true;
				status.textContent = '清理中…';
				callClean(cats).then(function(res) {
					ui.addNotification(null, E('p',
						'清理完成，共释放 ' + fmt(res.freed) + '。'), 'info');
					return callScan();
				}).then(function(fresh) {
					var node = self.render(fresh);
					var old = document.getElementById('cleaner-root');
					if (old && old.parentNode)
						old.parentNode.replaceChild(node, old);
				}).catch(function(err) {
					cleanBtn.disabled = false;
					status.textContent = '清理失败：' + err.message;
				});
			}
		}, '清理选中项');

		var rescanBtn = E('button', {
			class: 'btn',
			style: 'margin-left:8px',
			click: function() {
				status.textContent = '重新扫描中…';
				callScan().then(function(fresh) {
					var node = self.render(fresh);
					var old = document.getElementById('cleaner-root');
					if (old && old.parentNode)
						old.parentNode.replaceChild(node, old);
				});
			}
		}, '重新扫描');

		return E('div', { id: 'cleaner-root' }, [
			E('h2', '垃圾清理'),
			E('p', { style: 'opacity:.8' },
				'只清理白名单内的日志、缓存和残留文件，不动配置、固件和已装插件。' +
				'默认勾选的是安全项；RouteLink 统计和内存缓存按需手动勾。'),
			cards,
			E('div', { style: 'display:flex;flex-direction:column;gap:8px' }, rows),
			status,
			E('div', {}, [cleanBtn, rescanBtn])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});

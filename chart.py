"""Regenerate the README figure from the two monthly exports."""
import csv
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

def read_months(file, column):
    with open(file, encoding='utf-8-sig') as source:
        return {row['sales_month']: float(row[column]) for row in csv.DictReader(source)}

sales = read_months('results/12.csv', 'monthly_revenue')
cancelled = read_months('results/05.csv', 'cancellation_value')
months = sorted(sales)
fig, axes = plt.subplots(2,1, figsize=(11,6.3))
fig.subplots_adjust(left=.10,top=.88,bottom=.15,hspace=.55,right=.98)
for ax, data, title, color in zip(axes,[sales,cancelled],['Gross sales','Cancellation value'],['#096c73','#ad502e']):
    ax.bar(range(len(months)),[data[m]/1000 for m in months],color=color,width=.66)
    ax.patches[-1].set_alpha(.55)
    ax.set_title(title+' (£ thousands)',loc='left',weight='bold',color='#152a40')
    ax.set_xticks(range(len(months)),['Dec 10','Jan 11','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec*'])
    ax.spines[:].set_visible(False)
    ax.set_axisbelow(True)
    ax.grid(axis='y',color='#dfe6ed')
    ax.tick_params(length=0,pad=6,colors='#30445a')
    ax.yaxis.set_major_formatter(FuncFormatter(lambda y,_: f'{y:,.0f}'))
    ax.margins(y=.24,x=.01)
    i=months.index(max(data,key=data.get))
    ax.text(i,data[months[i]]/1000+ax.get_ylim()[1]*.04,f'{data[months[i]]/1000:,.1f}',ha='center',color=color,weight='bold')
fig.text(.10,.04,'* December 2011 covers only 1–9 December. One invoice accounts for 82.13% of cancellation value in that period.',fontsize=10,color='#30445a')
fig.savefig('monthly.png',dpi=145)

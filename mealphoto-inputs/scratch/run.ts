import { matchGenericFood as a } from './genericMatch'
import { matchGenericFood as b } from './genericMatchFixed'
for (const [g,n,p] of [['Pancakes, plain','Pancakes','cooked'],['Pancakes, plain, cooked','Pancakes','cooked'],['Pancakes','Pancakes','cooked'],['Rice, white, cooked','Rice','cooked'],['Chicken breast, grilled','Chicken','grilled'],['Corn, cooked','Corn','cooked'],['Fish, tuna, canned','Tuna','canned']] as const) {
  const x=a({genericName:g,name:n,preparation:p}), y=b({genericName:g,name:n,preparation:p})
  console.log(g,'| current:',x?.description,x?.per100g.calories,'| with preservation penalty:',y?.description,y?.per100g.calories)
}
